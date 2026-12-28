# Run with ruby Tests/Release/retries.rb. Exercise the actual shell checks
# with a simulated GitHub API; no runner, token or signing identity needed.
require 'yaml'
require 'json'
require 'open3'
require 'tempfile'

def jobs(workflow)
  source = File.read(File.join(__dir__, "../../.github/workflows/#{workflow}.yml"))
  YAML.safe_load(source, aliases: true).fetch('jobs')
end

def check(script, env, expected)
  Tempfile.create('output') do |file|
    _, err, status = Open3.capture3(env.merge('GITHUB_OUTPUT' => file.path), 'bash', '-c', script)
    raise "unexpected result: #{err}" unless status.success? == !expected.nil? && file.read.strip == expected.to_s
  end
end

release = jobs('release')
capacity = <<~'SH' + release.fetch('capacity-build-1')['steps'].first.fetch('run')
  gh() {
    case "$2" in
      repos/test/app/actions/runs/10/attempts/2/jobs?per_page=100) echo "$JOBS" ;;
      repos/test/app/check-runs/42/annotations) echo "$NOTES" ;;
      *) return 1 ;;
    esac
  }
SH

env = {'GITHUB_REPOSITORY'=>'test/app', 'GITHUB_RUN_ID'=>'10', 'GITHUB_RUN_ATTEMPT'=>'2',
       'GITHUB_STEP_SUMMARY'=>'/dev/null', 'NOTES'=>JSON.generate([{'annotation_level'=>'failure',
       'message'=>'The job was not acquired by Runner of type hosted even after multiple attempts'}])}
%w[build sign].each do |phase|
  attempts = (1..5).map { |i| "#{phase}-#{i}" }
  raise unless release.fetch(phase == 'build' ? 'sign-1' : 'attest')['needs'] == attempts
  attempts.each_with_index do |id, index|
    job = release.fetch(id)
    raise unless job.fetch('steps') == release.fetch("#{phase}-1").fetch('steps')
    intel = phase == 'sign' && index.even?
    raise unless job['runs-on'] == (intel ? 'macos-26-intel' : 'macos-26')
    gate = "capacity-#{id}"
    next if index == 4 && !release.key?(gate)
    raise unless release.fetch(gate)['needs'] == id
    raise unless ['always()', "always() && needs.#{id}.result != 'skipped'"].include?(release.fetch(gate)['if'])
    following = release.fetch(attempts.fetch(index+1))
    raise unless following['needs'] == gate && following['if'].include?("needs.#{gate}.outputs.retry == 'true'")
    row = {'name'=>id,
           'labels'=>[intel ? 'macos-26-intel' : 'macos-26'], 'runner_id'=>0, 'runner_name'=>'',
           'steps'=>[], 'status'=>'completed', 'conclusion'=>'cancelled', 'check_run_url'=>'https://api.github.com/check-runs/42'}
    sample = env.merge('GITHUB_JOB'=>gate,
                       'JOBS'=>JSON.generate('jobs'=>[row, row.merge('name'=>'earlier')]))
    check(capacity, sample, 'retry=true')
    %w[skipped success].each do |result|
      check(capacity, sample.merge('JOBS'=>JSON.generate('jobs'=>[row.merge('conclusion'=>result)])), '')
    end
    check(capacity, sample.merge('NOTES'=>'[]'), nil)
    check(capacity, sample.merge('JOBS'=>JSON.generate('jobs'=>[row.merge('runner_id'=>12, 'steps'=>[{}])])), nil)
    check(capacity, sample.merge('JOBS'=>JSON.generate('jobs'=>[row, row])), nil)
  end
end
signed = release.fetch('attest')['steps'].first.fetch('run')
success = {'result'=>'success', 'outputs'=>{'artifact'=>'123'}}
check(signed, {'SIGNERS'=>JSON.generate('sign-1'=>{'result'=>'cancelled'}, 'sign-2'=>success)}, 'artifact=123')
check(signed, {'SIGNERS'=>JSON.generate('sign-1'=>success, 'sign-2'=>success)}, nil)
puts 'PASS: release attempt order, capacity checks and unique signed artifact'
