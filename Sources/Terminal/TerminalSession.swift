import Foundation

struct TerminalSession: Identifiable, Codable {
    let id: UUID
    var name: String
    let startTime: Date
    var agentType: AgentType
    var workingDirectory: String
    var status: AgentStatus
    var lastTaskDescription: String?

    init(
        id: UUID = UUID(),
        name: String = "Terminal",
        agentType: AgentType = .bash,
        workingDirectory: String = NSHomeDirectory()
    ) {
        self.id = id
        self.name = name
        self.startTime = Date()
        self.agentType = agentType
        self.workingDirectory = workingDirectory
        self.status = .startup
    }
}
