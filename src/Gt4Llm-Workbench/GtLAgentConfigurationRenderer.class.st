"
I render the agent configuration of one work session in the workbench image: everything the agent image is to write into the agent folder, as records.

The work is split because the workbench image knows the Lepiter pages, the settings and the agent kind, while only the agent image knows the ports it bound. So I write nothing into the agent folder, and the agent image writes the folder from what I render with its own packages alone ({{gtClass:GtLWorkbenchConfigurationWriter}}).

{{gtMethod:GtLAgentConfigurationRenderer>>#render}} answers a {{gtClass:GtLRenderedAgentConfiguration}}, which the work session saves as agent-configuration.json in its session folder at every start and at Refresh configuration ({{gtClass:GtLRenderAgentConfigurationAction}}). It holds:
- the agent kind's contributions: hooks, settings keys of its setup and of the parts, files of its own ({{gtMethod:GtLAgentKind>>#configurationContributionsIn:}});
- the files of the configuration parts, written into a scratch folder in memory with the instructions and skill pages read again ({{gtMethod:GtLAgentConfigurationRenderer>>#partContributionsIn:}}), so a render writes nothing on disk and two renders never share a folder;
- for the delivery of the MCP servers by the agent folder's .mcp.json only, the agent image's MCP server with placeholders for the name and URL of the port it binds ({{gtMethod:GtLMcpDelivery>>#imageContributionsIn:}}).

Use me as `(GtLAgentConfigurationRenderer workSession: aWorkSession) render`; for a work session without an agent there is nothing to render, and {{gtMethod:GtLAgentConfigurationRenderer>>#render}} signals an error.
"
Class {
	#name : 'GtLAgentConfigurationRenderer',
	#superclass : 'Object',
	#instVars : [
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentConfigurationRenderer class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'rendering' }
GtLAgentConfigurationRenderer >> context [
	"What the workbench image knows of the work session: its spec, names and hook registry, the parts read again, no bound ports."

	^ (GtLAgentConfigurationContext workbenchImageOf: workSession)
		configurationParts: self resolvedParts;
		yourself
]

{ #category : 'accessing' }
GtLAgentConfigurationRenderer >> origin [
	"The origin of the parts' contributions: the built-in writer's, which writes them."

	^ GtLWorkbenchConfigurationWriter new label
]

{ #category : 'rendering' }
GtLAgentConfigurationRenderer >> partContributionsIn: aContext [
	"The configuration parts write their files as into an agent folder, the instructions first, into a scratch folder that becomes contributions. The scratch folder is on a memory file system, at the path of the session's scratch folder, so the texts name the agent folder as they would: a render writes nothing on disk, also when a check or a read-only workbench image asks for it, and two renders never share a folder."

	| aScratch |
	aScratch := FileSystem memory referenceTo: aContext scratchDirectory path.
	^ (GtLScratchFolderContributions origin: self origin)
		render: [ :aDirectory | 
			| aFolder |
			aFolder := GtLRenderScratchFolder
					directory: aDirectory
					sourceFileSystem: aContext scratchDirectory fileSystem.
			(GtLAgentConfigurationPart
				inWritingOrder: aContext configurationParts asArray)
				do: [ :each | each writeTo: aFolder for: aContext spec agentKind ] ]
		in: aScratch
		for: aContext agentFolder directory
]

{ #category : 'rendering' }
GtLAgentConfigurationRenderer >> render [
	"The agent kind's contributions, the parts', and for folder delivery the agent image's MCP server with placeholders, as records."

	| anAgentKind aContext theContributions |
	anAgentKind := workSession spec agentKind
			ifNil: [ ^ self
					error: 'the work session has no agent: there is no agent configuration to render' ].
	aContext := self context.
	theContributions := (anAgentKind configurationContributionsIn: aContext)
			, (self partContributionsIn: aContext).
	^ GtLRenderedAgentConfiguration
		workSessionName: workSession name
		agentKind: anAgentKind class jsonType
		records: (theContributions collect: [ :each | each asDictionary ]) asArray
				, (anAgentKind mcpDelivery imageContributionsIn: workSession) asArray
		renderedBy: self renderedBy
]

{ #category : 'accessing' }
GtLAgentConfigurationRenderer >> renderedBy [
	"The code version of the workbench code that rendered the configuration. No code digest: the workbench image's own code has none (only an agent image that loaded an export knows its digest)."

	^ OrderedDictionary new
		at: 'codeVersion' put: GtLAgentImageStartup codeVersion;
		yourself
]

{ #category : 'accessing' }
GtLAgentConfigurationRenderer >> resolvedParts [
	"The configuration parts with the instructions and skill pages read again: an edit of a page reaches the agent folder at the next start or Refresh configuration, while the spec keeps its snapshot."

	^ (workSession spec configurationParts
		collect: [ :each | each resolvedIn: workSession workbench lepiterDatabase ])
		asArray
]

{ #category : 'initialization' }
GtLAgentConfigurationRenderer >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]
