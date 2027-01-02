"
I am the run mode of a work session's agent: where and how its runs are launched and controlled.

The run modes are Terminal ({{gtClass:GtLTerminalRunMode}}), ACP inside the agent image ({{gtClass:GtLAcpRunMode}}), a detached process ({{gtClass:GtLDetachedRunMode}}) and no agent ({{gtClass:GtLNoAgentRunMode}}). Each one:
- adds the plan steps that start a run ({{gtMethod:GtLAgentRunMode>>#addStartActionsTo:launchStep:host:}}) and stops a live run ({{gtMethod:GtLAgentRunMode>>#stop:in:}})
- says what else it can do ({{gtMethod:GtLAgentRunMode>>#capabilities}}): continue a conversation, send a prompt into the live run, answer its permission requests
- probes a run's liveness ({{gtMethod:GtLAgentRunMode>>#livenessOf:in:}}): alive, gone or unknown; only gone ends a run
- stops what a launch started outside its operation when the launch ends without a started run ({{gtMethod:GtLAgentRunMode>>#abandon:in:after:}})
- decides, with the agent kind, whether a conversation's id is given before the launch or captured from the agent ({{gtMethod:GtLAgentRunMode>>#identityModeFor:}})

- says where it runs the agent in the labels of the starts ({{gtMethod:GtLAgentRunMode>>#runsInPhrase}}) and what keeps it from starting on this host ({{gtMethod:GtLAgentRunMode>>#refusalToStartIn:}})

A request chooses me apart from the agent kind ({{gtMethod:GtLWorkSessionRequest>>#useRunMode:}}); a start in another run mode changes me, and the spec keeps my record for a change back ({{gtMethod:GtLWorkSession>>#runModeFor:}}). The form and the tools call me the run mode.
"
Class {
	#name : 'GtLAgentRunMode',
	#superclass : 'GtLTypedRecord',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLAgentRunMode class >> agentFormChoices [
	"The form's choices of the run modes an agent runs in: #terminal, #acp and a client's."

	^ (self formChoices
		select: [ :each | (self formChoiceClassAt: each key) new hasAgent ])
		collect: [ :each | each key ]
]

{ #category : 'form' }
GtLAgentRunMode class >> formChoiceClassAt: aChoice [
	^ GtLFormChoices classUnder: self at: aChoice
]

{ #category : 'form' }
GtLAgentRunMode class >> formChoices [
	^ GtLFormChoices choicesUnder: self
]

{ #category : 'testing' }
GtLAgentRunMode class >> isAbstract [
	^ self == GtLAgentRunMode
]

{ #category : 'persistence' }
GtLAgentRunMode class >> jsonRole [
	^ #runMode
]

{ #category : 'accessing' }
GtLAgentRunMode class >> runsInPhraseOf: aChoice [
	"Where a start in the run mode aChoice runs the agent, as labels say it: in Terminal, through ACP."

	^ (self formChoiceClassAt: aChoice) new runsInPhrase
]

{ #category : 'accessing' }
GtLAgentRunMode class >> toolChoices [
	"The runMode values of the workbench MCP tools, and the run mode choice each one is: terminal and acp."

	^ ({GtLTerminalRunMode.
		GtLAcpRunMode}
		collect: [ :each | each new formChoice asString -> each new formChoice ])
		asOrderedDictionary
]

{ #category : 'launching' }
GtLAgentRunMode >> abandon: aRun in: aWorkSession after: anOperation [
	"The core calls me on every end of a launch operation whose run did not start (failed, cancelled at any step, timed out): stop what this mode started for aRun outside the operation's own children. Answers a report for the step, or nil when nothing was started."

	^ self subclassResponsibility
]

{ #category : 'agent' }
GtLAgentRunMode >> acpToolCallSourceFor: aToolUseId in: aWorkSession [
	"Only an ACP session has tool calls of its own in the agent image."

	^ nil
]

{ #category : 'permissions' }
GtLAgentRunMode >> addAnswerActionsTo: aPlan answer: anAnswer host: aHost [
	"Only sent when the capability canAnswerRequests is true."

	self error: self label , ' cannot answer the agent from the workbench'
]

{ #category : 'launching' }
GtLAgentRunMode >> addOpenGtWindowActionsTo: aPlan host: aHost [
	"When the user opens a GT window of a running image (Open a GT window): the actions that show the run's own tools there. None by default."

	
]

{ #category : 'launching' }
GtLAgentRunMode >> addPromptActionsTo: aPlan run: aRun prompt: aDictionary host: aHost [
	"Only sent when canPromptTheLiveRun:in: answers true. aDictionary is the prompt as the plan holds it (GtLAgentPromptAction)."

	self error: self label , ' cannot give a prompt to a live run'
]

{ #category : 'launching' }
GtLAgentRunMode >> addStartActionsTo: aPlan launchStep: anIndex host: aHost [
	"The actions that start the agent for the pending run that the step anIndex of aPlan prepares (its output launchId); the last one records its outcome (started with an identity, failed, timed out). The run's Prepare launch records a run still pending at the end as failed."

	self subclassResponsibility
]

{ #category : 'launching' }
GtLAgentRunMode >> canPromptTheLiveRun: aRun in: aWorkSession [
	"Whether a prompt can go into the live run itself instead of a new run that continues the conversation."

	^ false

]

{ #category : 'accessing' }
GtLAgentRunMode >> capabilities [
	^ Dictionary new
		at: #hasAgent put: self hasAgent;
		at: #canContinue put: false;
		at: #hasProcess put: false;
		at: #canSendInput put: false;
		at: #canAnswerRequests put: false;
		yourself
]

{ #category : 'testing' }
GtLAgentRunMode >> drivesTheAgentThroughAcp [
	^ false
]

{ #category : 'accessing' }
GtLAgentRunMode >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'views' }
GtLAgentRunMode >> gtRunModeFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Run mode';
		priority: 5;
		question: 'How does this run mode launch and drive the agent, and what does a run get from it?';
		items: [ {'Choice in the form' -> self formChoice.
				'Has an agent' -> self hasAgent.
				'Drives the agent through ACP' -> self drivesTheAgentThroughAcp.
				'Starts the agent from a wrapper script'
					-> self startsTheAgentFromAWrapperScript.
				'Trusts the agent folder' -> self trustsTheAgentFolder.
				'Start step' -> self startStepLabel.
				'Sets aside the other transcripts of a continued conversation'
					-> self setsAsideOtherTranscriptsOfAContinuedConversation.
				'Capabilities' -> self capabilities} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 300;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLAgentRunMode >> hasAgent [
	^ true
]

{ #category : 'launching' }
GtLAgentRunMode >> hasSentStartIn: anOperation [
	^ anOperation steps
		anySatisfy: [ :each | each label = self startStepLabel and: [ each isPending not ] ]
]

{ #category : 'testing' }
GtLAgentRunMode >> hostRefusalToStartIn: aWorkSession [
	"Why the host cannot start me now, found by asking it, as the guard of a change does when it runs (GtLCheckRunModeAction): a lookup too costly for menus; nil when it can."

	^ nil
]

{ #category : 'accessing' }
GtLAgentRunMode >> identityModeFor: anAgentKind [
	"The identity mode is per agent kind × run mode; a run mode that cannot pass the kind's own id says so."

	^ anAgentKind identityMode
]

{ #category : 'controlling' }
GtLAgentRunMode >> isRunning: aRun in: aWorkSession [
	^ self subclassResponsibility
]

{ #category : 'launching' }
GtLAgentRunMode >> livenessOf: aRun in: aWorkSession [
	"Alive, gone or unknown. Only gone ends a run; a run mode that sees its process directly knows one of the first two."

	^ (self isRunning: aRun in: aWorkSession)
		ifTrue: [ GtLAgentLiveness alive ]
		ifFalse: [ GtLAgentLiveness gone ]
]

{ #category : 'validation' }
GtLAgentRunMode >> mcpDeliveryChoiceOf: aMcpDelivery [
	"The choice of the form that shows aMcpDelivery for my launches."

	^ aMcpDelivery formChoice
]

{ #category : 'validation' }
GtLAgentRunMode >> mcpDeliveryChoicesFrom: theChoices [
	"The MCP deliveries (choice key -> label) the form offers for my launches."

	^ theChoices
]

{ #category : 'validation' }
GtLAgentRunMode >> mcpDeliveryLabelOf: aMcpDelivery [
	"How the form names aMcpDelivery for my launches."

	^ aMcpDelivery label
]

{ #category : 'validation' }
GtLAgentRunMode >> mcpDeliveryNoteFor: anAgentKind [
	^ nil
]

{ #category : 'validation' }
GtLAgentRunMode >> notesFor: aRequest [
	"What the form tells about this run mode with the request's settings, without refusing Create."

	^ #()
]

{ #category : 'launching' }
GtLAgentRunMode >> prepare: aRun in: aWorkSession launch: anAgentLaunch [
	"The core created the pending run; write what the start steps need. Answers a message for the Prepare launch step."

	^ ''
]

{ #category : 'validation' }
GtLAgentRunMode >> problemsOfMcpServers: theServers for: anAgentKind [
	"What the delivery of anAgentKind cannot carry of theServers to the agent in my launches (GtLMcpDelivery>>#problemsOfMcpServers:in:)."

	(self hasAgent and: [ anAgentKind notNil ]) ifFalse: [ ^ #() ].
	^ anAgentKind mcpDelivery problemsOfMcpServers: theServers in: self
]

{ #category : 'permissions' }
GtLAgentRunMode >> readPendingRequestsIn: aWorkSession then: aBlock [
	"The permission requests and questions the live run waits for and the workbench can answer (GtLPendingPermission, GtLPendingQuestion), read without blocking the caller: aBlock gets them and nil, or none and why. None unless the capability canAnswerRequests says so."

	aBlock
		value: #()
		value: 'the run mode ' , self label , ' cannot answer the agent from the workbench'
]

{ #category : 'validation' }
GtLAgentRunMode >> refusalToRun: anAgentKind [
	"Why I cannot run an agent of anAgentKind, or nil."

	^ nil
]

{ #category : 'validation' }
GtLAgentRunMode >> refusalToStartIn: aWorkSession [
	"Why a start of mine cannot open where aWorkSession's agent runs, besides its agent kind and its MCP servers, or nil."

	^ nil
]

{ #category : 'launching' }
GtLAgentRunMode >> resumeLineFor: aConversation in: aWorkSession [
	^ aWorkSession spec agentKind resumeLineFor: aConversation in: aWorkSession
]

{ #category : 'accessing' }
GtLAgentRunMode >> runsInPhrase [
	"Where I run the agent, as the start choices and the Runs in row say it: Start and continue in Terminal."

	^ 'in ' , self class formLabel
]

{ #category : 'accessing' }
GtLAgentRunMode >> sessionPropertiesOf: aWorkSession [
	"An agent that runs cannot be changed from outside: its properties are those of the next run."

	^ GtLNextRunProperties workSession: aWorkSession
]

{ #category : 'conversations' }
GtLAgentRunMode >> setsAsideOtherTranscriptsOfAContinuedConversation [
	"Whether the agent this mode runs may show another copy of a continued conversation than the one it continues, so Create renames the others."

	^ false
]

{ #category : 'validation' }
GtLAgentRunMode >> shortRefusalToStart [
	"A few words of what refusalToStartIn: refuses, or nil."

	^ nil
]

{ #category : 'launching' }
GtLAgentRunMode >> startStepLabel [
	"The label of the step after which something of this mode may run outside the operation."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentRunMode >> startsTheAgentFromAWrapperScript [
	^ false
]

{ #category : 'controlling' }
GtLAgentRunMode >> stop: aRun in: aWorkSession [
	"Stop the live run aRun; answers what was done, #notRunning when nothing runs."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentRunMode >> trustsTheAgentFolder [
	"Whether a launch trusts the agent folder, so that an agent reads the folder's project files; Terminal does at its start."

	^ false
]

{ #category : 'launching' }
GtLAgentRunMode >> writeMcpConfigurationOf: aRun in: aWorkSession [
	"The run's MCP configuration file, when the agent kind takes its servers from one."

	(aWorkSession spec agentKind mcpConfigurationFor: aRun in: aWorkSession)
		ifNotNil: [ :aConfiguration | 
			aWorkSession system host
				writeJson: aConfiguration
				to: (aWorkSession mcpConfigurationFileOf: aRun) ]
]
