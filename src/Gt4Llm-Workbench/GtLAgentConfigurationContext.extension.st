Extension { #name : 'GtLAgentConfigurationContext' }

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationContext class >> workbenchImageOf: aWorkSession [
	"What the workbench image knows when it writes the workbench's configuration itself (Create, Refresh, Delete): the work session's spec and names, its hook registry, no bound ports, no VM session."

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
		host: aWorkSession environment host;
		yourself
]
