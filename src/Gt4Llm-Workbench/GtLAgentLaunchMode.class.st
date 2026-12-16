"
I am how the agent of a work session is run and controlled: in a Terminal window, as a detached process, through ACP inside the session image, or not at all (GtLNoAgentLaunchMode). I give the steps that start and stop a run and, where my capabilities allow, the steps that prompt the live run or answer its permission requests. I decide whether a conversation's id is given before the launch or captured from the agent, probe a run's liveness (alive, gone or unknown: only gone ends a run), and stop what a launch started when it ends without a started run (abandon:in:after:).
"
Class {
	#name : 'GtLAgentLaunchMode',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLAgentLaunchMode class >> formChoiceClassAt: aChoice [
	^ GtLFormChoices classUnder: self at: aChoice
]

{ #category : 'form' }
GtLAgentLaunchMode class >> formChoices [
	^ GtLFormChoices choicesUnder: self
]

{ #category : 'testing' }
GtLAgentLaunchMode class >> isAbstract [
	^ self == GtLAgentLaunchMode
]

{ #category : 'persistence' }
GtLAgentLaunchMode class >> jsonRole [
	^ #launchMode
]

{ #category : 'launching' }
GtLAgentLaunchMode >> abandon: aRun in: aWorkSession after: anOperation [
	"The core calls me on every end of a launch operation whose run did not start (failed, cancelled at any step, timed out): stop what this mode started for aRun outside the operation's own children. Answers a report for the step, or nil when nothing was started."

	^ self subclassResponsibility
]

{ #category : 'agent' }
GtLAgentLaunchMode >> acpToolCallSourceFor: aToolUseId in: aWorkSession [
	"Only an ACP session has tool calls of its own in the session image."

	^ nil
]

{ #category : 'permissions' }
GtLAgentLaunchMode >> addAnswerPermissionStepsTo: anOperation for: aWorkSession answer: anAnswer [
	"Only sent when the capability canAnswerPermissions is true."

	self error: self label , ' cannot answer the agent from the workbench'
]

{ #category : 'windows' }
GtLAgentLaunchMode >> addOpenGtWindowStepsTo: anOperation for: aWorkSession [
	"When the user opens a GT window of a running image (Open a GT window): the steps that show the run's own tools there. None by default."

	
]

{ #category : 'launching' }
GtLAgentLaunchMode >> addPromptStepsTo: anOperation for: aWorkSession run: aRun prompt: aString [
	"Only sent when canPromptTheLiveRun:in: answers true."

	self error: self label , ' cannot give a prompt to a live run'

]

{ #category : 'launching' }
GtLAgentLaunchMode >> addStartStepsTo: anOperation for: aWorkSession run: aRun [
	"The steps that start the agent for the pending run aRun; the last one records its outcome (started with an identity, failed, timed out). The core marks a run still pending at the end as failed."

	self subclassResponsibility
]

{ #category : 'launching' }
GtLAgentLaunchMode >> canPromptTheLiveRun: aRun in: aWorkSession [
	"Whether a prompt can go into the live run itself instead of a new run that continues the conversation."

	^ false

]

{ #category : 'accessing' }
GtLAgentLaunchMode >> capabilities [
	^ Dictionary new
		at: #hasAgent put: self hasAgent;
		at: #canContinue put: false;
		at: #hasProcess put: false;
		at: #canSendInput put: false;
		at: #canAnswerPermissions put: false;
		yourself
]

{ #category : 'testing' }
GtLAgentLaunchMode >> drivesTheAgentThroughAcp [
	^ false
]

{ #category : 'accessing' }
GtLAgentLaunchMode >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentLaunchMode >> hasAgent [
	^ true
]

{ #category : 'launching' }
GtLAgentLaunchMode >> hasSentStartIn: anOperation [
	^ anOperation steps
		anySatisfy: [ :each | each label = self startStepLabel and: [ each isPending not ] ]
]

{ #category : 'accessing' }
GtLAgentLaunchMode >> identityModeFor: anAgentKind [
	"The identity mode is per agent kind × launch mode; a launch mode that cannot pass the kind's own id says so."

	^ anAgentKind identityMode
]

{ #category : 'controlling' }
GtLAgentLaunchMode >> isRunning: aRun in: aWorkSession [
	^ self subclassResponsibility
]

{ #category : 'launching' }
GtLAgentLaunchMode >> livenessOf: aRun in: aWorkSession [
	"Alive, gone or unknown. Only gone ends a run; a launch mode that sees its process directly knows one of the first two."

	^ (self isRunning: aRun in: aWorkSession)
		ifTrue: [ GtLAgentLiveness alive ]
		ifFalse: [ GtLAgentLiveness gone ]
]

{ #category : 'validation' }
GtLAgentLaunchMode >> mcpDeliveryChoiceOf: aMcpDelivery [
	"The choice of the form that shows aMcpDelivery for my launches."

	^ aMcpDelivery formChoice
]

{ #category : 'validation' }
GtLAgentLaunchMode >> mcpDeliveryChoicesFrom: theChoices [
	"The MCP deliveries (choice key -> label) the form offers for my launches."

	^ theChoices
]

{ #category : 'validation' }
GtLAgentLaunchMode >> mcpDeliveryLabelOf: aMcpDelivery [
	"How the form names aMcpDelivery for my launches."

	^ aMcpDelivery label
]

{ #category : 'validation' }
GtLAgentLaunchMode >> mcpDeliveryNoteFor: anAgentKind [
	^ nil
]

{ #category : 'validation' }
GtLAgentLaunchMode >> notesFor: aRequest [
	"What the form tells about this launch mode with the request's settings, without refusing Create."

	^ #()
]

{ #category : 'launching' }
GtLAgentLaunchMode >> prepare: aRun in: aWorkSession launch: anAgentLaunch [
	"The core created the pending run; write what the start steps need. Answers a message for the Prepare launch step."

	^ ''
]

{ #category : 'validation' }
GtLAgentLaunchMode >> problemsOfMcpServers: theServers for: anAgentKind [
	"What the delivery of anAgentKind cannot carry of theServers to the agent in my launches (GtLMcpDelivery>>#problemsOfMcpServers:in:)."

	(self hasAgent and: [ anAgentKind notNil ]) ifFalse: [ ^ #() ].
	^ anAgentKind mcpDelivery problemsOfMcpServers: theServers in: self
]

{ #category : 'permissions' }
GtLAgentLaunchMode >> readPendingRequestsIn: aWorkSession then: aBlock [
	"The permission requests and questions the live run waits for and the workbench can answer (GtLPendingPermission, GtLPendingQuestion), read without blocking the caller: aBlock gets them and nil, or none and why. None unless the capability canAnswerPermissions says so."

	aBlock
		value: #()
		value: 'the run mode ' , self label , ' cannot answer the agent from the workbench'
]

{ #category : 'validation' }
GtLAgentLaunchMode >> refusalToRun: anAgentKind [
	"Why I cannot run an agent of anAgentKind, or nil."

	^ nil
]

{ #category : 'launching' }
GtLAgentLaunchMode >> resumeLineFor: aConversation in: aWorkSession [
	^ aWorkSession spec agentKind resumeLineFor: aConversation in: aWorkSession
]

{ #category : 'accessing' }
GtLAgentLaunchMode >> sessionPropertiesOf: aWorkSession [
	"An agent that runs cannot be changed from outside: its properties are those of the next run."

	^ GtLNextRunProperties workSession: aWorkSession
]

{ #category : 'conversations' }
GtLAgentLaunchMode >> setsAsideOtherTranscriptsOfAContinuedConversation [
	"Whether the agent this mode runs may show another copy of a continued conversation than the one it continues, so Create renames the others."

	^ false
]

{ #category : 'launching' }
GtLAgentLaunchMode >> startStepLabel [
	"The label of the step after which something of this mode may run outside the operation."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentLaunchMode >> startsTheAgentFromAWrapperScript [
	^ false
]

{ #category : 'controlling' }
GtLAgentLaunchMode >> stop: aRun in: aWorkSession [
	"Stop the live run aRun; answers what was done, #notRunning when nothing runs."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentLaunchMode >> trustsTheAgentFolder [
	"Whether a launch trusts the agent folder, so that an agent reads the folder's project files; Terminal does at its start."

	^ false
]

{ #category : 'launching' }
GtLAgentLaunchMode >> writeMcpConfigurationOf: aRun in: aWorkSession [
	"The run's MCP configuration file, when the agent kind takes its servers from one."

	(aWorkSession spec agentKind mcpConfigurationFor: aRun in: aWorkSession)
		ifNotNil: [ :aConfiguration | 
			(GtLAtomicFile on: (aWorkSession mcpConfigurationFileOf: aRun))
				writeJson: aConfiguration ]
]
