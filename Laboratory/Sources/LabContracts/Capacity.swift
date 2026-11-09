import Foundation

/// Pure byte arithmetic. No host measurement, allocation, guessed reserve or
/// claim that an image minimum represents a measured workload peak.
public enum ByteUnit: UInt64 { case bytes = 1, GB = 1_000_000_000, GiB = 1_073_741_824 }

public enum Capacity {
    public static func bytes(_ count: UInt64, unit: ByteUnit) throws -> UInt64 {
        let (n, overflow) = count.multipliedReportingOverflow(by: unit.rawValue)
        try require(!overflow, "capacity.unitOverflow"); return n
    }
    public static func sum(_ values: [UInt64]) throws -> UInt64 {
        try require(values.count <= 4096, "capacity.bound")
        return try values.reduce(0) { a, b in
            let (n, overflow) = a.addingReportingOverflow(b)
            try require(!overflow, "capacity.sumOverflow"); return n
        }
    }
    public struct DiskUsage {
        public let logicalBytes, allocatedBytes: UInt64
        public init(logicalBytes: UInt64, allocatedBytes: UInt64) {
            self.logicalBytes = logicalBytes; self.allocatedBytes = allocatedBytes
        }
    }
    public struct Plan {
        public let imageMinimumDisk, imageMinimumRAM, configuredDisk, configuredRAM: UInt64
        public let measuredWorkloadDiskPeak, measuredWorkloadRAMPeak, measuredHostRAMPeak: UInt64?
        public let restoreMedia, fullCopies, stagingOverlap, logs, caches, results: [DiskUsage]
        public let diskReserve, ramReserve: UInt64
        public let supported, samplesComplete: Bool
        public init(imageMinimumDisk: UInt64, imageMinimumRAM: UInt64, configuredDisk: UInt64, configuredRAM: UInt64,
                    measuredWorkloadDiskPeak: UInt64?, measuredWorkloadRAMPeak: UInt64?, measuredHostRAMPeak: UInt64?,
                    restoreMedia: [DiskUsage], fullCopies: [DiskUsage], stagingOverlap: [DiskUsage], logs: [DiskUsage], caches: [DiskUsage], results: [DiskUsage],
                    diskReserve: UInt64, ramReserve: UInt64, supported: Bool, samplesComplete: Bool) {
            self.imageMinimumDisk = imageMinimumDisk; self.imageMinimumRAM = imageMinimumRAM
            self.configuredDisk = configuredDisk; self.configuredRAM = configuredRAM
            self.measuredWorkloadDiskPeak = measuredWorkloadDiskPeak; self.measuredWorkloadRAMPeak = measuredWorkloadRAMPeak; self.measuredHostRAMPeak = measuredHostRAMPeak
            self.restoreMedia = restoreMedia; self.fullCopies = fullCopies; self.stagingOverlap = stagingOverlap
            self.logs = logs; self.caches = caches; self.results = results
            self.diskReserve = diskReserve; self.ramReserve = ramReserve; self.supported = supported; self.samplesComplete = samplesComplete
        }
    }
    public struct Assessment: Equatable {
        public let state: String
        public let requiredDisk, requiredRAM: UInt64?
        public let logicalInventory, allocatedInventory: UInt64
    }
    /// All measured peaks are concurrent aggregate byte observations for the
    /// caller's declared workload, not per-guest peaks that can be summed later.
    /// Inventory is simultaneous storage; use allocated bytes, retain logical
    /// presentation separately. Additional workload growth is conservative.
    public static func assess(_ p: Plan, availableDisk: UInt64, availableRAM: UInt64) throws -> Assessment {
        let files = p.restoreMedia + p.fullCopies + p.stagingOverlap + p.logs + p.caches + p.results
        let logical = try sum(files.map(\.logicalBytes)); let allocated = try sum(files.map(\.allocatedBytes))
        func result(_ s: String, _ d: UInt64? = nil, _ r: UInt64? = nil) -> Assessment {
            Assessment(state: s, requiredDisk: d, requiredRAM: r, logicalInventory: logical, allocatedInventory: allocated)
        }
        guard p.supported, p.configuredDisk >= p.imageMinimumDisk, p.configuredRAM >= p.imageMinimumRAM else { return result("blocked") }
        guard p.samplesComplete, let disk = p.measuredWorkloadDiskPeak, let ram = p.measuredWorkloadRAMPeak, let host = p.measuredHostRAMPeak else { return result("unknown") }
        guard p.configuredDisk >= disk, p.configuredRAM >= ram else { return result("blocked") }
        let requiredDisk = try sum([allocated, disk, p.diskReserve])
        let requiredRAM = try sum([max(p.configuredRAM, ram), host, p.ramReserve])
        return result(availableDisk >= requiredDisk && availableRAM >= requiredRAM ? "modelAllowed" : "blocked", requiredDisk, requiredRAM)
    }
}
