Extension { #name : 'GtLAgentConfigurationContext' }

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationContext class >> managerOf: aWorkSession [
	"What the manager knows when it writes the workbench's configuration itself (Create, Refresh, Delete): the work session's spec and names, its hook registry, no bound ports, no VM session."

	^ (self
		descriptor: (GtLWorkSessionDescriptor new
				name: aWorkSession name;
				title: aWorkSession title;
				spec: aWorkSession spec;
				appearance: aWorkSession appearance;
				hookRegistry: aWorkSession workbench layout registryDirectory fullName;
				yourself)
		sessionDirectory: aWorkSession directory
		boundPorts: Dictionary new
		vmSessionId: nil)
		agentFolder: aWorkSession agentFolder;
		platform: aWorkSession environment platform;
		yourself
]
