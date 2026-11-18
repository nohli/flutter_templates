// Verify the system share sheet in a screenshot from the task-owned simulator.
import Foundation
import Vision

let request = VNRecognizeTextRequest()
request.recognitionLevel = .fast
try VNImageRequestHandler(url: URL(fileURLWithPath: CommandLine.arguments[1])).perform([request])
let labels = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string.lowercased() }
exit(labels.contains("copy") || labels.contains("airdrop") ? 0 : 1)
