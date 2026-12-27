"
I am the Terminal run mode: the agent's command-line program runs in a terminal window, where the user works with it.

A launch trusts the agent folder, writes the run's prompt file, MCP configuration, environment file ({{gtClass:GtLAgentEnvironmentFile}}) and wrapper script ({{gtClass:GtLAgentWrapperScript}}), opens the terminal of the spec ({{gtClass:GtLWorkSessionSpec}}), or else the host's default one ({{gtClass:GtLTerminalApplication}}), on the wrapper, and waits for the pid file the wrapper writes. That process is the run's identity and tells whether the run is alive. The workbench cannot type into the live run: Continue starts a new run that resumes the conversation.

A launch that ends without a started agent after its terminal was opened writes a cancelled marker before it reads the pid file (before that, it only deletes the environment file): a wrapper that starts late exits, and an agent that already started is stopped ({{gtMethod:GtLTerminalLaunchMode>>#refuseLateStartOf:in:}}), so no agent runs without an owner.
"
Class {
	#name : 'GtLTerminalLaunchMode',
	#superclass : 'GtLAgentLaunchMode',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLTerminalLaunchMode class >> formLabel [
	<gtLWorkbenchFormChoice: 1>
	^ 'Terminal'
]

{ #category : 'persistence' }
GtLTerminalLaunchMode class >> jsonType [
	^ 'terminal'
]

{ #category : 'form' }
GtLTerminalLaunchMode class >> useFormChoiceIn: aRequest [
	aRequest useLaunchMode: GtLTerminalLaunchMode new
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> abandon: aRun in: aWorkSession after: anOperation [
	"A launch that ends without a started agent deletes the environment file; once the wrapper was sent, only after the cancelled marker, so a late wrapper exits instead of running without its values."

	(self hasSentStartIn: anOperation)
		ifFalse: [ aWorkSession environment host
				deleteTree: (self environmentFileOf: aRun in: aWorkSession).
			^ nil ].
	aRun
		endBecause: (self refuseLateStartOf: aRun in: aWorkSession)
		at: aWorkSession now.
	aWorkSession environment host
		deleteTree: (self environmentFileOf: aRun in: aWorkSession).
	^ aRun endReason
]

{ #category : 'steps' }
GtLTerminalLaunchMode >> addStartActionsTo: aPlan launchStep: anIndex host: aHost [
	aPlan add: GtLTrustAgentFolderAction new.
	(aPlan
		add: (GtLStartAgentProcessAction
				launchStep: anIndex
				label: self startStepLabel
				hostIntent: self startHostIntent)) beCommitPoint.
	aPlan add: (GtLWaitForAgentProcessAction launchStep: anIndex)
]

{ #category : 'accessing' }
GtLTerminalLaunchMode >> agentEnvironmentFileOf: aRun in: aWorkSession [
	^ (GtLAgentEnvironmentFile
		file: (self environmentFileOf: aRun in: aWorkSession)
		variables: aWorkSession resolvedAgentEnvironment)
		shell: aWorkSession environment host shell;
		yourself
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> cancelledMarkerOf: aRun in: aWorkSession [
	^ aWorkSession fileNamed: 'cancelled-' , aRun launchId
]

{ #category : 'accessing' }
GtLTerminalLaunchMode >> capabilities [
	^ super capabilities
		at: #canContinue put: true;
		at: #hasProcess put: true;
		yourself
]

{ #category : 'accessing' }
GtLTerminalLaunchMode >> environmentFileOf: aRun in: aWorkSession [
	^ aWorkSession workbench privateDirectory
		/ (aWorkSession name , '-' , aRun launchId , '.env')
]

{ #category : 'accessing' }
GtLTerminalLaunchMode >> formChoice [
	^ #terminal
]

{ #category : 'controlling' }
GtLTerminalLaunchMode >> isRunning: aRun in: aWorkSession [
	^ aRun notNil
		and: [ aRun hasEnded not
				and: [ aRun identity notNil
						and: [ aRun identity isAliveIn: aWorkSession environment host processes ] ] ]
]

{ #category : 'accessing' }
GtLTerminalLaunchMode >> label [
	^ 'terminal'
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> pidFileOf: aRun in: aWorkSession [
	^ aWorkSession fileNamed: 'run-' , aRun launchId , '.pid'
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> prepare: aRun in: aWorkSession launch: anAgentLaunch [
	^ (self
		writeLaunchFilesOf: aRun
		in: aWorkSession
		continuing: anAgentLaunch isContinuation) fullName
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> refuseLateStartOf: aRun in: aWorkSession [
	"The wrapper writes its pid file, then exits if the cancelled marker exists, else execs. The marker is written before the pid file is read, so a late agent either sees the marker or left its pid file for this read, and is stopped."

	| aProcessService anIdentity |
	aWorkSession environment host
		write: aRun launchId
		to: (self cancelledMarkerOf: aRun in: aWorkSession).
	aProcessService := aWorkSession environment host processes.
	anIdentity := (aProcessService
			readPidFile: (self pidFileOf: aRun in: aWorkSession))
			ifNotNil: [ :aPid | aProcessService identityOf: aPid ].
	anIdentity
		ifNil: [ ^ 'launch abandoned: no agent runs for it, and a wrapper that starts late exits' ].
	^ 'launch abandoned: the agent that started late (pid '
		, anIdentity pid printString , ') was stopped: '
		, (aProcessService
				terminate: anIdentity
				waiter: aWorkSession environment waiter
				timeout: aWorkSession workbench settings terminateTimeout) asString
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> start: aRun in: aWorkSession step: aStep [
	| aTerminal |
	aTerminal := aWorkSession spec terminalApplication
			ifNil: [ aWorkSession environment host defaultTerminalApplication ].
	aStep
		message: (aStep
				spawn: (aTerminal
						commandToOpen: (self wrapperFileOf: aRun in: aWorkSession)
						titled: aWorkSession title
						colored: aWorkSession appearance
						in: aWorkSession)) printString
]

{ #category : 'steps' }
GtLTerminalLaunchMode >> startHostIntent [
	"The intent of the host my start step needs: a terminal opens one."

	^ #terminalLaunch
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> startStepLabel [
	^ 'Open terminal'
]

{ #category : 'testing' }
GtLTerminalLaunchMode >> startsTheAgentFromAWrapperScript [
	^ true
]

{ #category : 'controlling' }
GtLTerminalLaunchMode >> stop: aRun in: aWorkSession [
	| aResult |
	(aRun notNil and: [ aRun identity notNil ]) ifFalse: [ ^ #notRunning ].
	aResult := aWorkSession environment host processes
			terminate: aRun identity
			waiter: aWorkSession environment waiter
			timeout: aWorkSession workbench settings terminateTimeout.
	aRun
		endBecause: 'stopped by the workbench (' , aResult , ')'
		at: aWorkSession now.
	aWorkSession writeDescriptor.
	^ aResult
]

{ #category : 'testing' }
GtLTerminalLaunchMode >> trustsTheAgentFolder [
	^ true
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> waitForProcessOf: aRun in: aWorkSession step: aStep [
	| aPidFile aPid anOutcome aProcessService |
	aPidFile := self pidFileOf: aRun in: aWorkSession.
	aProcessService := aWorkSession environment host processes.
	anOutcome := (aStep
			waitFor: 'the pid file ' , aPidFile basename
			until: [ (aPid := aProcessService readPidFile: aPidFile) notNil ]
			timeout: aWorkSession workbench settings agentLaunchTimeout)
			ifTrue: [ (aProcessService identityOf: aPid)
					ifNil: [ GtLLaunchOutcome
							failed: 'the agent process ' , aPid printString , ' ended at once' ]
					ifNotNil: [ :anIdentity | 
						GtLLaunchOutcome
							started: (anIdentity
									launchId: aRun launchId;
									yourself) ] ]
			ifFalse: [ GtLLaunchOutcome
					timedOut: 'no pid file after '
							, aWorkSession workbench settings agentLaunchTimeout printString
							, ' (did macOS ask for Automation permission for Terminal?)' ].
	aRun identity: anOutcome identity.
	^ anOutcome
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> wrapperFileOf: aRun in: aWorkSession [
	^ aWorkSession
		fileNamed: 'launch-' , aRun launchId
				, aWorkSession environment host shell wrapperExtension
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> wrapperFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	^ (self
		wrapperScriptFor: aRun
		conversation: aConversation
		in: aWorkSession
		continuing: aBoolean) contents
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> wrapperScriptFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	| aShell aPidFile aScript |
	aShell := aWorkSession environment host shell.
	aPidFile := self pidFileOf: aRun in: aWorkSession.
	aScript := (GtLAgentWrapperScript
			folder: aWorkSession agentFolder directory
			environmentFile: (self agentEnvironmentFileOf: aRun in: aWorkSession)
			inheritedEnvironment: aWorkSession environment inheritedEnvironment
			commandLine: (aWorkSession spec agentKind
					terminalCommandLineFor: aRun
					conversation: aConversation
					in: aWorkSession
					continuing: aBoolean))
			shell: aShell;
			unsetAlso: aWorkSession spec agentKind removedVariableNames;
			addLine: (aShell exportLine: 'GTL_WORKBENCH_LAUNCH_ID' value: aRun launchId);
			yourself.
	(aWorkSession spec agentKind launchVariablesIn: aWorkSession)
		keysAndValuesDo: [ :aName :aValue | aScript addLine: (aShell exportLine: aName value: aValue) ].
	^ aScript
		addLine: (aShell pidLine: aPidFile);
		addLine: (aShell
				exitLineIfExists: (self cancelledMarkerOf: aRun in: aWorkSession)
				removing: aPidFile);
		yourself
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> writeEnvironmentOf: aRun in: aWorkSession [
	(self agentEnvironmentFileOf: aRun in: aWorkSession) write
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> writeLaunchFilesOf: aRun in: aWorkSession continuing: aBoolean [
	| aConversation aWrapper |
	aConversation := aWorkSession conversationOf: aRun.
	aWorkSession environment host
		write: (aWorkSession spec agentKind terminalPromptOf: aRun in: aWorkSession)
				withUnixLineEndings
		to: (aWorkSession promptFileOf: aRun).
	self writeMcpConfigurationOf: aRun in: aWorkSession.
	self writeEnvironmentOf: aRun in: aWorkSession.
	aWrapper := self wrapperFileOf: aRun in: aWorkSession.
	aWorkSession environment host
		write: (self
				wrapperFor: aRun
				conversation: aConversation
				in: aWorkSession
				continuing: aBoolean)
		to: aWrapper.
	^ aWrapper
]
