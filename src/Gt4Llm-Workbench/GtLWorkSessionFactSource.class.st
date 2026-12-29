"
I am where the plans of a work session's operations read their facts: what its spec and descriptor persist and what the monitor's latest probe saw.

A planner never probes: it reads the values that can change before the plan runs as facts, through the plan's {{gtClass:GtLPlanFacts}}, which asks me only for the facts it needs, once each. The facts a plan read are its basis, so a plan shown before one of them changed is refused as stale; a value one operation persisted reaches a later one this way, never as a slot of an earlier plan.

Each fact is a method of mine marked {{gtPragma:gtLWorkSessionFact}} ({{gtMethod:GtLWorkSessionFactSource>>#factNames}}); a planner that needs another fact adds such a method, and nothing else changes. Examples: {{gtMethod:GtLWorkSessionFactSource>>#imageIdentity}}, the image process a plan that ends the image is for; {{gtMethod:GtLWorkSessionFactSource>>#saveRefusal}}, why the image cannot save itself at Stop; {{gtMethod:GtLWorkSessionFactSource>>#lifecycleHooks}}, the spec's hooks whose actions join the plans. My Facts view lists them with their values.
"
Class {
	#name : 'GtLWorkSessionFactSource',
	#superclass : 'GtLFactSource',
	#instVars : [
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLWorkSessionFactSource class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> agentKind [
	"The type of the spec's agent kind, or nil without an agent: a start renders the agent configuration only for an agent."

	<gtLWorkSessionFact>
	^ workSession spec agentKind ifNotNil: [ :aKind | aKind class jsonType ]
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> agentRunAlive [
	"Whether an agent run was alive at the latest probe: Stop image says that the agent keeps running without its image."

	<gtLWorkSessionFact>
	^ workSession latestProbe
		ifNil: [ false ]
		ifNotNil: [ :theFacts | theFacts agentRunAlive ]
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> codePolicy [
	"The record of the spec's code policy: Change agent image code replaces it, and its undo writes it back."

	<gtLWorkSessionFact>
	^ workSession spec codePolicy asSpecDictionary
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> conversationAwaitingImport [
	"The conversation a failed Create recorded and did not bring in yet, as its record, or nil: Retry brings it in first."

	<gtLWorkSessionFact>
	^ (workSession agent
		ifNotNil: [ :anAgent | anAgent conversationAwaitingImport ])
		ifNotNil: [ :aConversation | aConversation origin asSpecDictionary ]
]

{ #category : 'reading' }
GtLWorkSessionFactSource >> factAt: aKey ifAbsent: aBlock [
	(self factNames includes: aKey) ifFalse: [ ^ aBlock value ].
	^ self perform: aKey asSymbol
]

{ #category : 'reading' }
GtLWorkSessionFactSource >> factNames [
	"The facts a plan can read: my methods marked <gtLWorkSessionFact>, in the order of their names. A planner that needs a new fact of the work session adds a method so marked, and nothing else changes."

	^ ((Pragma
		allNamed: #gtLWorkSessionFact
		from: self class
		to: GtLWorkSessionFactSource)
		collect: [ :each | each method selector asString ]) asSet asSortedCollection
		asArray
]

{ #category : 'views' }
GtLWorkSessionFactSource >> factTextOf: aName [
	^ [ GtLCanonicalJson
		lineOf: (GtLCanonicalJson literalOf: (self factAt: aName ifAbsent: [ nil ])) ]
		on: Error
		do: [ :anError | 
			anError
				return: (('cannot be read: ' , anError description) asRopedText foreground: Color red) ]
]

{ #category : 'views' }
GtLWorkSessionFactSource >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Facts';
		priority: 10;
		question: 'Which facts of this work session can a plan read now, with which values, and which cannot be read and why?';
		items: [ self factNames collect: [ :each | each -> (self factTextOf: each) ] ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> heldProcesses [
	"What the agent image holds for the user: whether its watchdog interrupted a process, and the names of the restored processes it suspended (GtLHeldProcessesPlanner)."

	<gtLWorkSessionFact>
	^ Dictionary new
		at: 'interrupted' put: workSession interruptedProcess notNil;
		at: 'suspendedRestored'
			put: ((workSession restoredProcessesIn: 'suspended')
					collect: [ :each | each at: 'name' ]) asArray;
		yourself
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> imageAlive [
	"Whether the image process was alive at the latest probe: true, false, or nil before the first probe."

	<gtLWorkSessionFact>
	^ workSession latestProbe ifNotNil: [ :theFacts | theFacts imageAlive ]
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> imageAnswers [
	"Whether the image runs, as the latest probe saw it, and answers through a verified control channel: a Refresh configuration asks it to write at once. Read from the probe, not from the state, so that a plan stays fresh while another operation holds the work session."

	<gtLWorkSessionFact>
	^ workSession latestProbe
		ifNil: [ false ]
		ifNotNil: [ :theFacts | 
			theFacts isImageRunning
				and: [ theFacts isNotResponding not
						and: [ theFacts isStartupFailed not and: [ workSession imageController canEvaluate ] ] ] ]
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> imageIdentity [
	"The image process a plan that ends or interrupts the image is for, by its pid and start time, or nil."

	<gtLWorkSessionFact>
	^ workSession imageController identity
		ifNotNil: [ :anIdentity | anIdentity asDictionary ]
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> imageNotResponding [
	"Whether the image process lives but does not answer, as the latest probe saw it: Refresh configuration is refused then."

	<gtLWorkSessionFact>
	^ workSession latestProbe
		ifNil: [ false ]
		ifNotNil: [ :theFacts | theFacts isNotResponding ]
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> imageSource [
	"The record of the image source the spec names: Retry provisions the installation with it."

	<gtLWorkSessionFact>
	^ workSession spec imageSource asSpecDictionary
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> lifecycleHookProblems [
	"Which hooks add nothing where: each problem's hook type and entry point (GtLLifecycleHookProblem>>#asFact), not its error text, so a hook whose message varies does not make a plan shown stale."

	<gtLWorkSessionFact>
	^ (workSession problems hookProblems collect: [ :each | each asFact ]) asArray
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> lifecycleHooks [
	<gtLWorkSessionFact>
	^ (workSession spec lifecycleHooks collect: [ :each | each asSpecDictionary ])
		asArray
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> mcpServiceNames [
	"The names of the spec's MCP services, in their order: the next service added is named after their count."

	<gtLWorkSessionFact>
	^ (workSession spec services select: [ :each | each isMcp ])
		collect: [ :each | each name ]
		as: Array
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> preCopyHooks [
	"The records of the pre-copy hooks of the spec's image source."

	<gtLWorkSessionFact>
	^ (workSession spec preCopyHooks collect: [ :each | each asSpecDictionary ])
		asArray
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> processesOwnedByEarlierOperations [
	"The processes that operations of the work session which did not end done still own and that still run (GtLPendingUndo>>#liveProcessesOn:), as the operation's label and the pid. Retry is refused while there is one."

	<gtLWorkSessionFact>
	| aTarget aHost theOwned |
	aTarget := workSession operationTarget.
	aHost := aTarget environment host.
	theOwned := OrderedCollection new.
	aTarget operations
		do: [ :anOperation | 
			(anOperation pendingUndo liveProcessesOn: aHost)
				do: [ :each | 
					theOwned
						add: (OrderedDictionary new
								at: 'operation' put: anOperation label;
								at: 'pid' put: each pid;
								yourself) ] ].
	^ theOwned asArray
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> promptableLiveRun [
	"The launch id of the live run its run mode can prompt directly (ACP), or nil: Continue the conversation prompts that run instead of starting a new one. A live run that ended outside the workbench (its adapter lost the session) changes it at the next probe, so a plan shown before is stale."

	<gtLWorkSessionFact>
	| aRun |
	aRun := workSession agent currentRun.
	^ (workSession runMode canPromptTheLiveRun: aRun in: workSession)
		ifTrue: [ aRun launchId ]
		ifFalse: [ nil ]
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> runMode [
	"The form choice of the spec's run mode: the agent's planners choose its actions."

	<gtLWorkSessionFact>
	^ workSession spec runMode formChoice
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> saveRefusal [
	"Why the image cannot save itself at Stop now, or nil. Only a ready image saves, through its verified control channel: a starting or failed image would keep its half-done start, and an image that does not respond would not start its save. A crashed image may still have a channel flagged verified, so the liveness comes first."

	<gtLWorkSessionFact>
	| theFacts aChannel |
	theFacts := workSession latestProbe ifNil: [ ^ 'it was not probed yet' ].
	theFacts imageAlive = false ifTrue: [ ^ 'the image process is not running' ].
	theFacts isNotResponding ifTrue: [ ^ 'the image does not respond' ].
	aChannel := workSession imageController controlChannel.
	(aChannel notNil and: [ aChannel isVerified ])
		ifFalse: [ ^ 'no verified control channel' ].
	theFacts imageState = #failed ifTrue: [ ^ 'its startup failed' ].
	theFacts imageState = #ready ifFalse: [ ^ 'it has not reported ready' ].
	^ nil
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> servicePorts [
	<gtLWorkSessionFact>
	| thePorts |
	thePorts := Dictionary new.
	workSession services do: [ :each | thePorts at: each name put: each port ].
	^ thePorts
]

{ #category : 'initialization' }
GtLWorkSessionFactSource >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> setupResult [
	<gtLWorkSessionFact>
	^ workSession setupResult
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> unsavedWorkReadable [
	"Whether the work session's own work since its latest start can be read now: a quit without saving or a kill keeps it for the next start, else loses it."

	<gtLWorkSessionFact>
	^ (GtLUnsavedWork workSession: workSession) isReadable
]

{ #category : 'facts' }
GtLWorkSessionFactSource >> worldMarking [
	"The title and the colour, as hex, that mark the image's worlds, and the form choice of the run mode that adds its tools there."

	<gtLWorkSessionFact>
	^ Dictionary new
		at: 'title' put: workSession title;
		at: 'tint' put: workSession appearance tint asHexString;
		at: 'runMode' put: workSession runMode formChoice;
		yourself
]
