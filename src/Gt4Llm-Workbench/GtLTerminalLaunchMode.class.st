"
I run the agent's CLI in a terminal window: I trust the agent folder, open the terminal with the resume or start line, and wait for the agent process to record the run's identity.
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
		ifFalse: [ (self environmentFileOf: aRun in: aWorkSession) ensureDelete.
			^ nil ].
	aRun
		endBecause: (self refuseLateStartOf: aRun in: aWorkSession)
		at: aWorkSession now.
	(self environmentFileOf: aRun in: aWorkSession) ensureDelete.
	^ aRun endReason
]

{ #category : 'steps' }
GtLTerminalLaunchMode >> addStartStepsTo: anOperation for: aWorkSession run: aRun [
	(anOperation
		addStep: 'Trust agent folder'
		do: [ :aStep | aStep message: (aWorkSession agentFolder trustWith: aWorkSession) ])
		intent: 'marks the agent folder as trusted for the agent (only its own key)'.
	(anOperation
		addStep: self startStepLabel
		do: [ :aStep | 
			self
				start: aRun
				in: aWorkSession
				step: aStep ])
		beCommitPoint: 'opens the terminal that runs the agent; from here stopping means stopping the agent'.
	(anOperation
		addStep: 'Wait for the agent process'
		do: [ :aStep | 
			aWorkSession
				record: (self
						waitForProcessOf: aRun
						in: aWorkSession
						step: aStep)
				of: aRun
				step: aStep ])
		intent: 'waits for the agent process and records the run''s identity or its failure'
]

{ #category : 'accessing' }
GtLTerminalLaunchMode >> agentEnvironmentFileOf: aRun in: aWorkSession [
	^ (GtLAgentEnvironmentFile
		file: (self environmentFileOf: aRun in: aWorkSession)
		variables: aWorkSession resolvedAgentEnvironment)
		shell: aWorkSession environment platform shell;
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
						and: [ aRun identity isAliveIn: aWorkSession environment processRunner ] ] ]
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

	| aRunner anIdentity |
	(GtLAtomicFile on: (self cancelledMarkerOf: aRun in: aWorkSession))
		write: aRun launchId.
	aRunner := aWorkSession environment processRunner.
	anIdentity := (aRunner readPidFile: (self pidFileOf: aRun in: aWorkSession))
			ifNotNil: [ :aPid | aRunner identityOf: aPid ].
	anIdentity
		ifNil: [ ^ 'launch abandoned: no agent runs for it, and a wrapper that starts late exits' ].
	^ 'launch abandoned: the agent that started late (pid '
		, anIdentity pid printString , ') was stopped: '
		, (aRunner
				terminate: anIdentity
				waiter: aWorkSession environment waiter
				timeout: aWorkSession workbench settings terminateTimeout) asString
]

{ #category : 'launching' }
GtLTerminalLaunchMode >> start: aRun in: aWorkSession step: aStep [
	| aTerminal |
	aTerminal := aWorkSession spec terminalApplication
			ifNil: [ aWorkSession environment platform defaultTerminalApplication ].
	aStep
		message: (aStep
				spawn: (aTerminal
						commandToOpen: (self wrapperFileOf: aRun in: aWorkSession)
						titled: aWorkSession title
						colored: aWorkSession appearance
						in: aWorkSession)) printString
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
	aResult := aWorkSession environment processRunner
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
	| aPidFile aPid anOutcome aRunner |
	aPidFile := self pidFileOf: aRun in: aWorkSession.
	aRunner := aWorkSession environment processRunner.
	anOutcome := (aStep
			waitFor: 'the pid file ' , aPidFile basename
			until: [ (aPid := aRunner readPidFile: aPidFile) notNil ]
			timeout: aWorkSession workbench settings agentLaunchTimeout)
			ifTrue: [ (aRunner identityOf: aPid)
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
				, aWorkSession environment platform shell wrapperExtension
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
	aShell := aWorkSession environment platform shell.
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
	(GtLAtomicFile on: (aWorkSession promptFileOf: aRun))
		write: (aWorkSession spec agentKind terminalPromptOf: aRun in: aWorkSession)
				withUnixLineEndings.
	self writeMcpConfigurationOf: aRun in: aWorkSession.
	self writeEnvironmentOf: aRun in: aWorkSession.
	aWrapper := self wrapperFileOf: aRun in: aWorkSession.
	(GtLAtomicFile on: aWrapper)
		write: (self
				wrapperFor: aRun
				conversation: aConversation
				in: aWorkSession
				continuing: aBoolean).
	^ aWrapper
]
