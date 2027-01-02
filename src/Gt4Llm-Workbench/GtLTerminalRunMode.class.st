"
I am the Terminal run mode: the agent's command-line program runs in a terminal window, where the user works with it.

A launch trusts the agent folder, writes the run's prompt file, MCP configuration, environment file ({{gtClass:GtLAgentEnvironmentFile}}) and wrapper script ({{gtClass:GtLAgentWrapperScript}}), opens the terminal the spec names ({{gtClass:GtLWorkSessionSpec}}), or else the host's default one ({{gtClass:GtLTerminalApplication}}), on the wrapper, and waits for the pid file the wrapper writes. That process is the run's identity and tells whether the run is alive. The workbench cannot type into the live run: Continue starts a new run that resumes the conversation. {{gtClass:GtLDetachedRunMode}} runs the same wrapper as a background process, without a window.

A launch that ends without a started agent deletes the run's environment file. When the terminal was opened already, it first writes a cancelled marker and then reads the pid file ({{gtMethod:GtLTerminalRunMode>>#refuseLateStartOf:in:}}): a wrapper that starts later sees the marker and exits, and an agent that started meanwhile is stopped, so no agent runs without an owner.
"
Class {
	#name : 'GtLTerminalRunMode',
	#superclass : 'GtLAgentRunMode',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLTerminalRunMode class >> formLabel [
	<gtLWorkbenchFormChoice: 1>
	^ 'Terminal'
]

{ #category : 'persistence' }
GtLTerminalRunMode class >> jsonType [
	^ 'terminal'
]

{ #category : 'form' }
GtLTerminalRunMode class >> useFormChoiceIn: aRequest [
	aRequest useRunMode: GtLTerminalRunMode new
]

{ #category : 'launching' }
GtLTerminalRunMode >> abandon: aRun in: aWorkSession after: anOperation [
	"A launch that ends without a started agent deletes the environment file; once the wrapper was sent, only after the cancelled marker, so a late wrapper exits instead of running without its values."

	(self hasSentStartIn: anOperation)
		ifFalse: [ aWorkSession system host
				deleteTree: (self environmentFileOf: aRun in: aWorkSession).
			^ nil ].
	aRun
		endBecause: (self refuseLateStartOf: aRun in: aWorkSession)
		at: aWorkSession now.
	aWorkSession system host
		deleteTree: (self environmentFileOf: aRun in: aWorkSession).
	^ aRun endReason
]

{ #category : 'steps' }
GtLTerminalRunMode >> addStartActionsTo: aPlan launchStep: anIndex host: aHost [
	aPlan add: GtLTrustAgentFolderAction new.
	(aPlan
		add: (GtLStartAgentProcessAction
				launchStep: anIndex
				label: self startStepLabel
				hostIntent: self startHostIntent)) beCommitPoint.
	aPlan add: (GtLWaitForAgentProcessAction launchStep: anIndex)
]

{ #category : 'accessing' }
GtLTerminalRunMode >> agentEnvironmentFileOf: aRun in: aWorkSession [
	^ (GtLAgentEnvironmentFile
		file: (self environmentFileOf: aRun in: aWorkSession)
		variables: aWorkSession resolvedAgentEnvironment)
		shell: aWorkSession system host shell;
		yourself
]

{ #category : 'launching' }
GtLTerminalRunMode >> cancelledMarkerOf: aRun in: aWorkSession [
	^ aWorkSession fileNamed: 'cancelled-' , aRun launchId
]

{ #category : 'accessing' }
GtLTerminalRunMode >> capabilities [
	^ super capabilities
		at: #canContinue put: true;
		at: #hasProcess put: true;
		yourself
]

{ #category : 'accessing' }
GtLTerminalRunMode >> environmentFileOf: aRun in: aWorkSession [
	^ aWorkSession workbench privateDirectory
		/ (aWorkSession name , '-' , aRun launchId , '.env')
]

{ #category : 'accessing' }
GtLTerminalRunMode >> formChoice [
	^ #terminal
]

{ #category : 'testing' }
GtLTerminalRunMode >> hostRefusalToStartIn: aWorkSession [
	"A work session that names no terminal application opens the host's default one, which must find its program: on Linux the host's program search may find none (GtLLinuxTerminalApplication>>#program)."

	aWorkSession spec terminalApplication ifNotNil: [ ^ nil ].
	^ [ aWorkSession system host defaultTerminalApplication refusalToOpen ]
		on: Error
		do: [ :anError | anError messageText ]
]

{ #category : 'controlling' }
GtLTerminalRunMode >> isRunning: aRun in: aWorkSession [
	^ aRun notNil
		and: [ aRun hasEnded not
				and: [ aRun identity notNil
						and: [ aRun identity isAliveIn: aWorkSession system host processes ] ] ]
]

{ #category : 'accessing' }
GtLTerminalRunMode >> label [
	^ 'terminal'
]

{ #category : 'launching' }
GtLTerminalRunMode >> pidFileOf: aRun in: aWorkSession [
	^ aWorkSession fileNamed: 'run-' , aRun launchId , '.pid'
]

{ #category : 'launching' }
GtLTerminalRunMode >> prepare: aRun in: aWorkSession launch: anAgentLaunch [
	^ (self
		writeLaunchFilesOf: aRun
		in: aWorkSession
		continuing: anAgentLaunch isContinuation) fullName
]

{ #category : 'validation' }
GtLTerminalRunMode >> refusalToStartIn: aWorkSession [
	"A work session that names no terminal application opens the host's default one: a host that has not built terminal launches says so; one whose system has no default terminal (a client's host) is named with the work session, which names none, not with a profile, as the change of a work session's run mode reaches it."

	| aHost |
	aWorkSession spec terminalApplication ifNotNil: [ ^ nil ].
	aHost := aWorkSession system host.
	[ aHost refuseUnless: #terminalLaunch ]
		on: Error
		do: [ :anError | ^ anError messageText ].
	^ [ aHost defaultTerminalApplication.
	nil ]
		on: Error
		do: [ :anError | 
			'the workbench has no default terminal on ' , aHost systemName
				, ', and this work session names no terminal application' ]
]

{ #category : 'launching' }
GtLTerminalRunMode >> refuseLateStartOf: aRun in: aWorkSession [
	"The wrapper writes its pid file, then exits if the cancelled marker exists, else execs. The marker is written before the pid file is read, so a late agent either sees the marker or left its pid file for this read, and is stopped."

	| aProcessService anIdentity |
	aWorkSession system host
		write: aRun launchId
		to: (self cancelledMarkerOf: aRun in: aWorkSession).
	aProcessService := aWorkSession system host processes.
	anIdentity := (aProcessService
			readPidFile: (self pidFileOf: aRun in: aWorkSession))
			ifNotNil: [ :aPid | aProcessService identityOf: aPid ].
	anIdentity
		ifNil: [ ^ 'launch abandoned: no agent runs for it, and a wrapper that starts late exits' ].
	^ 'launch abandoned: the agent that started late (pid '
		, anIdentity pid printString , ') was stopped: '
		, (aProcessService
				terminate: anIdentity
				poller: aWorkSession system poller
				timeout: aWorkSession workbench settings terminateTimeout) asString
]

{ #category : 'validation' }
GtLTerminalRunMode >> shortRefusalToStart [
	^ 'no terminal'
]

{ #category : 'launching' }
GtLTerminalRunMode >> start: aRun in: aWorkSession step: aContext [
	aContext
		message: (aContext
				spawn: ((self terminalApplicationOf: aWorkSession)
						commandToOpen: (self wrapperFileOf: aRun in: aWorkSession)
						titled: aWorkSession title
						colored: aWorkSession appearance
						in: aWorkSession)) printString
]

{ #category : 'steps' }
GtLTerminalRunMode >> startHostIntent [
	"The intent of the host my start step needs: a terminal opens one."

	^ #terminalLaunch
]

{ #category : 'launching' }
GtLTerminalRunMode >> startStepLabel [
	^ 'Open terminal'
]

{ #category : 'testing' }
GtLTerminalRunMode >> startsTheAgentFromAWrapperScript [
	^ true
]

{ #category : 'controlling' }
GtLTerminalRunMode >> stop: aRun in: aWorkSession [
	| aResult |
	(aRun notNil and: [ aRun identity notNil ]) ifFalse: [ ^ #notRunning ].
	aResult := aWorkSession system host processes
			terminate: aRun identity
			poller: aWorkSession system poller
			timeout: aWorkSession workbench settings terminateTimeout.
	aRun
		endBecause: 'stopped by the workbench (' , aResult , ')'
		at: aWorkSession now.
	aWorkSession writeDescriptor.
	^ aResult
]

{ #category : 'launching' }
GtLTerminalRunMode >> terminalApplicationOf: aWorkSession [
	"The terminal the spec names, else the default one of the host."

	^ aWorkSession spec terminalApplication
		ifNil: [ aWorkSession system host defaultTerminalApplication ]
]

{ #category : 'testing' }
GtLTerminalRunMode >> trustsTheAgentFolder [
	^ true
]

{ #category : 'launching' }
GtLTerminalRunMode >> waitForProcessOf: aRun in: aWorkSession step: aContext [
	| aPidFile aPid anOutcome aProcessService |
	aPidFile := self pidFileOf: aRun in: aWorkSession.
	aProcessService := aWorkSession system host processes.
	anOutcome := (aContext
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
							, (self terminalApplicationOf: aWorkSession) launchTimeoutHint ].
	aRun identity: anOutcome identity.
	^ anOutcome
]

{ #category : 'launching' }
GtLTerminalRunMode >> wrapperFileOf: aRun in: aWorkSession [
	^ aWorkSession
		fileNamed: 'launch-' , aRun launchId , aWorkSession system host shell wrapperExtension
]

{ #category : 'launching' }
GtLTerminalRunMode >> wrapperFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	^ (self
		wrapperScriptFor: aRun
		conversation: aConversation
		in: aWorkSession
		continuing: aBoolean) contents
]

{ #category : 'launching' }
GtLTerminalRunMode >> wrapperScriptFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	| aShell aPidFile aScript |
	aShell := aWorkSession system host shell.
	aPidFile := self pidFileOf: aRun in: aWorkSession.
	aScript := (GtLAgentWrapperScript
			folder: aWorkSession agentFolder directory
			environmentFile: (self agentEnvironmentFileOf: aRun in: aWorkSession)
			inheritedEnvironment: aWorkSession system inheritedEnvironment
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
GtLTerminalRunMode >> writeEnvironmentOf: aRun in: aWorkSession [
	(self agentEnvironmentFileOf: aRun in: aWorkSession) write
]

{ #category : 'launching' }
GtLTerminalRunMode >> writeLaunchFilesOf: aRun in: aWorkSession continuing: aBoolean [
	| aConversation aWrapper |
	aConversation := aWorkSession agent conversationOf: aRun.
	aWorkSession system host
		write: (aWorkSession spec agentKind terminalPromptOf: aRun in: aWorkSession)
				withUnixLineEndings
		to: (aWorkSession promptFileOf: aRun).
	self writeMcpConfigurationOf: aRun in: aWorkSession.
	self writeEnvironmentOf: aRun in: aWorkSession.
	aWrapper := self wrapperFileOf: aRun in: aWorkSession.
	aWorkSession system host
		write: (self
				wrapperFor: aRun
				conversation: aConversation
				in: aWorkSession
				continuing: aBoolean)
		to: aWrapper.
	^ aWrapper
]
