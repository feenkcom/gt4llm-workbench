"
I am the background worker of a workbench that probes its work sessions and keeps their facts.

I run while the workbench is active: one {{gtMethod:GtLWorkbenchMonitor>>#tick}} per transcript period (2 s by default) and a probe once per monitor period (5 s), so that views, gates and workbench MCP tools read the facts I cached and never wait for an image. My work:
- I probe each work session in its own protected process, stopped at the probe timeout (10 s): ports, status files, process identities, control channels, pulse and crash reports, giving its {{gtClass:GtLWorkSessionProbe}}; and the ports of the workbench's ranges, which validation reads instead of probing.
- I consume the hook records the agents' runs drop in `registry/`, capture the conversation id of a run that gave it neither at its launch nor by a hook record (Codex without hooks) from the agent's own files, read transcripts in a bounded number of chunks per tick, and end the runs whose agent process is gone.
- I renew the lease when no renewal process does, sweep the trash, measure resources ({{gtClass:GtLWorkSessionResources}}) into `measurements/`, never into a session folder, and emit one Beacon signal per probe cycle ({{gtClass:GtLMonitorCycleSignal}}).

A workbench image that does not hold the lease runs me but writes nothing: no record consumed, no id captured, no measurement, no sweep. I announce a change of a work session ({{gtClass:GtLWorkSessionChanged}}) only when something changed, after it was persisted; a subscriber that fails is noted as one of my errors (my Monitor view) and stops nothing else.
"
Class {
	#name : 'GtLWorkbenchMonitor',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'process',
		'lastProbe',
		'running',
		'errors',
		'ticks',
		'lastResourceMeasure',
		'probesInFlight',
		'probeMutex',
		'transcriptBacklog',
		'listeningPorts',
		'portRangeProbe',
		'installationClaims',
		'pendingTitleWrites',
		'probesAgain',
		'lastIdentityScans',
		'seenCompletedPrompts'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLWorkbenchMonitor class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> addAgentFactsTo: theFacts for: aWorkSession [
	"Only a run whose liveness is gone ends; an unknown one keeps it. The agent kind completes what the run mode sees (GtLAgentKind>>#liveness:of:in:). A run mode that tells whether the agent works (ACP) reports the ends of its turns (isTurnEndIn:of:in:)."

	| aRun aModeLiveness aLiveness |
	aRun := aWorkSession agent currentRun.
	aModeLiveness := aRun
			ifNil: [ GtLAgentLiveness gone ]
			ifNotNil: [ aWorkSession runMode livenessOf: aRun in: aWorkSession ].
	aRun
		ifNotNil: [ self
				noteTurnEndIn: aModeLiveness
				of: aRun
				in: aWorkSession ].
	aLiveness := aRun
			ifNil: [ aModeLiveness ]
			ifNotNil: [ aWorkSession spec agentKind
					liveness: aModeLiveness
					of: aRun
					in: aWorkSession ].
	theFacts agentLiveness: aLiveness.
	theFacts latestAgentEvent: (aRun ifNotNil: [ aRun latestEvent ]).
	(aRun notNil and: [ aLiveness isGone and: [ aRun hasEnded not ] ])
		ifTrue: [ self recordEndOf: aRun in: aWorkSession ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> addCrashFactsTo: theFacts for: aWorkSession [
	"My image process that is gone while no operation runs crashed: a stop or a kill forgets the image process when it ends. Its reason names the operation that was interrupted, if that was the last one, since it may have stopped the image."

	| aController |
	theFacts imageAlive ifTrue: [ ^ self ].
	aController := aWorkSession imageController.
	(aWorkSession isBusy not and: [ aController imageProcess notNil ])
		ifTrue: [ (aController noteCrashAt: theFacts probedAt after: aWorkSession interruptedOperation)
				ifNotNil: [ :aCrash | aWorkSession journalCrash: aCrash ] ].
	theFacts crash: aController lastCrash
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> addImageFactsTo: theFacts status: aStartupStatus for: aWorkSession [
	"A stale status file does not keep a live image Starting: when the image's own control channel verifies, it is ready. An image whose pulse says that it does not respond is not connected to (see probePortRange). A live image keeps its ports reserved (GtLPortAllocator>>#keepReservationsOf:)."

	| anIdentity aController isStale isAnswering |
	aController := aWorkSession imageController.
	anIdentity := self liveIdentityOf: aWorkSession status: aStartupStatus.
	theFacts imageAlive: anIdentity notNil.
	(anIdentity notNil and: [ aWorkSession isBusy not ])
		ifTrue: [ self adoptIfUnknown: aStartupStatus by: aWorkSession.
			workbench portAllocator keepReservationsOf: aWorkSession ].
	theFacts imageState: (self imageStateOf: anIdentity status: aStartupStatus).
	theFacts
		startedOutside: (aWorkSession imageController imageProcess notNil
				and: [ aWorkSession imageController imageProcess isStartedOutside ]).
	theFacts imageAlive
		ifFalse: [ ^ theFacts
				channelVerified: false;
				channelTimedOut: false;
				mcpAnswers: false ].
	self
		addPulseFactsTo: theFacts
		status: aStartupStatus
		identity: anIdentity
		for: aWorkSession.
	isAnswering := theFacts pulseNotRespondingReason isNil.
	isStale := self isStale: aStartupStatus of: anIdentity.
	(isAnswering
		and: [ aWorkSession isBusy not and: [ theFacts imageState = #ready or: [ isStale ] ] ])
		ifTrue: [ aController ensureChannel ].
	theFacts
		channelVerified: (aController controlChannel notNil
				and: [ aController controlChannel isVerified ]).
	(isStale and: [ aWorkSession isBusy not and: [ theFacts channelVerified ] ])
		ifTrue: [ theFacts imageState: #ready ].
	theFacts
		channelTimedOut: (aController controlChannel notNil
				and: [ aController controlChannel isTimedOut ]).
	theFacts
		mcpAnswers: (isAnswering
				and: [ theFacts imageState = #ready
						and: [ aWorkSession mcpService notNil
								and: [ self system portProbe answersMcpAt: aWorkSession mcpService port ] ] ])
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> addInstallationFactsTo: theFacts for: aWorkSession [
	"From the other rows' last facts: the OS is not asked again."

	aWorkSession installation ifNil: [ ^ self ].
	(workbench workSessions
		detect: [ :each | 
			each ~~ aWorkSession
				and: [ each installation notNil
						and: [ each installation directory = aWorkSession installation directory
								and: [ each latestProbe notNil and: [ each latestProbe imageAlive = true ] ] ] ] ]
		ifNone: [ nil ])
		ifNotNil: [ :anOther | theFacts installationUser: anOther name ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> addPortFactsTo: theFacts for: aWorkSession [
	"A port that is held while the image process is not alive is held by another process (a conflict), unless another work session claims it: its image may run on it, or it recorded the port too (a copied session folder, say); the next Start moves the port if it is still held then. The ports of an image that does not respond are not connected to (see probePortRange): they stay the ones it bound. While my image is alive its ports are not bound to: the bind would race with its own."

	| thePorts theClaimed |
	thePorts := (aWorkSession services collect: [ :each | each port ])
			reject: [ :each | each isNil ].
	theFacts
		listeningPorts: (theFacts pulseNotRespondingReason
				ifNil: [ (thePorts
						select: [ :each | 
							theFacts imageAlive
								ifTrue: [ self system portProbe isListening: each ]
								ifFalse: [ self system portProbe isHeld: each ] ]) asArray ]
				ifNotNil: [ thePorts asArray ]).
	theFacts imageAlive ifTrue: [ ^ theFacts foreignPorts: #() ].
	theClaimed := workbench portAllocator claimedPortsExcept: aWorkSession name.
	theFacts
		foreignPorts: (theFacts listeningPorts reject: [ :each | theClaimed includes: each ])
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> addPulseFactsTo: theFacts status: aStartupStatus identity: anIdentity for: aWorkSession [
	"Only the pulse of the live image's own VM session counts, and only while this workbench image probed without a gap: after the workbench image itself slept, a pulse written before says nothing yet. Without a pulse of that VM session (its watchdog has not written one yet) nothing is added."

	| aPulse |
	(aStartupStatus notNil
		and: [ (self isStale: aStartupStatus of: anIdentity) not ])
		ifFalse: [ ^ self ].
	aPulse := self imagePulseOf: aWorkSession.
	(aPulse notNil and: [ aPulse vmSessionId = aStartupStatus vmSessionId ])
		ifFalse: [ ^ self ].
	theFacts pulse: aPulse.
	(aWorkSession latestProbe notNil
		and: [ theFacts probedAt - aWorkSession latestProbe probedAt
				< workbench settings unresponsiveAfter ]) ifFalse: [ ^ self ].
	theFacts
		pulseNotRespondingReason: (self
				pulseNotRespondingReasonOf: aPulse
				identity: anIdentity
				at: theFacts probedAt)
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> adoptIfUnknown: aStartupStatus by: aWorkSession [
	"A live image the work session did not spawn in this workbench image or an earlier one (an outside restart) is adopted; the adoption is persisted, so it keeps its meaning after a workbench image restart."

	(aStartupStatus isNil or: [ aStartupStatus identity isNil ]) ifTrue: [ ^ self ].
	(aStartupStatus identity isAliveIn: self system host processes)
		ifFalse: [ ^ self ].
	(aWorkSession imageController identity notNil
		and: [ aStartupStatus identity isSameProcessAs: aWorkSession imageController identity ])
		ifTrue: [ ^ self ].
	aWorkSession
		critical: [ aWorkSession imageController adoptFrom: aStartupStatus.
			aWorkSession writeDescriptorUnlessReadOnly ]
		ifLocked: [ nil ]
]

{ #category : 'running' }
GtLWorkbenchMonitor >> announce: anAspect of: aWorkSession [
	"After what I applied was persisted and its record deleted: a subscriber that fails is noted, and stops neither the tick nor the other work sessions."

	self
		protect: [ aWorkSession announceAspect: anAspect ]
		in: 'announcement of ' , aWorkSession name asString
]

{ #category : 'private' }
GtLWorkbenchMonitor >> announceChange [
	workbench
		ifNotNil: [ :aWorkbench | aWorkbench announcer announce: GtLWorkbenchMonitorChanged new ]
]

{ #category : 'hooks' }
GtLWorkbenchMonitor >> captureIdentities [
	"A run whose agent gives its id neither at the launch nor by a hook record (Codex without trusted hooks) gets it from the agent's own files, and once more after it ended without one; never in a busy work session, whose operation may capture it itself."

	workbench workSessions
		do: [ :aWorkSession | 
			| isCaptured |
			isCaptured := false.
			(aWorkSession isBusy not
				and: [ aWorkSession agent awaitsCapturedIdentity
						or: [ self takesTheLastIdentityScanOf: aWorkSession ] ])
				ifTrue: [ self
						protect: [ aWorkSession
								critical: [ isCaptured := aWorkSession agent captureIdentity ]
								ifLocked: [ nil ] ]
						in: 'identity of the run of ' , aWorkSession name asString ].
			isCaptured ifTrue: [ self announce: #agent of: aWorkSession ] ]
]

{ #category : 'hooks' }
GtLWorkbenchMonitor >> consumeRecords: theFiles ofLaunch: aLaunchId [
	"Each record is applied and persisted, and only then deleted; the change is announced after the last one (announce:of:). The records of a busy work session wait for the end of its operation; a record of an unknown launch may belong to a work session not scanned yet: it is kept for an hour."

	| aWorkSession isChanged |
	aWorkSession := workbench workSessions
			detect: [ :each | (each agent runWithLaunchId: aLaunchId) notNil ]
			ifNone: [ ^ theFiles do: [ :each | self dropIfOld: each ] ].
	aWorkSession isBusy ifTrue: [ ^ self ].
	isChanged := false.
	aWorkSession
		critical: [ (aWorkSession spec agentKind sortedRecordFiles: theFiles)
				do: [ :each | 
					aWorkSession
						consumeAgentEvent: (aWorkSession spec agentKind eventFromRecordFile: each).
					self system host deleteTree: each.
					isChanged := true ].
			aWorkSession moveSameSecondTurnEndAfterItsPrompt
				ifTrue: [ isChanged := true ] ]
		ifLocked: [ nil ].
	isChanged ifTrue: [ self announce: #agent of: aWorkSession ]
]

{ #category : 'hooks' }
GtLWorkbenchMonitor >> consumeRegistry [
	| aDirectory theFiles |
	aDirectory := workbench layout registryDirectory.
	aDirectory exists ifFalse: [ ^ self ].
	theFiles := aDirectory files
			select: [ :each | GtLAgentEvent isRecordFile: each ].
	(theFiles groupedBy: [ :each | GtLAgentEvent launchIdOfFile: each ])
		keysAndValuesDo: [ :aLaunchId :theRecords | 
			self
				protect: [ self consumeRecords: theRecords ofLaunch: aLaunchId ]
				in: 'hook records of ' , aLaunchId ]
]

{ #category : 'hooks' }
GtLWorkbenchMonitor >> dropIfOld: aRecordFile [
	self system now
		- (DateAndTime fromUnixTime: (GtLAgentEvent epochOfFile: aRecordFile))
		> 1 hour ifTrue: [ self system host deleteTree: aRecordFile ]
]

{ #category : 'accessing' }
GtLWorkbenchMonitor >> errors [
	^ errors
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> factsFor: aWorkSession [
	| theFacts aStatus |
	theFacts := GtLWorkSessionProbe new.
	theFacts probedAt: self system now.
	theFacts
		hasDirectory: (aWorkSession directory notNil and: [ aWorkSession directory exists ]).
	theFacts problems: aWorkSession problems snapshot.
	theFacts
		installationComplete: (aWorkSession installation notNil
				and: [ aWorkSession installation isCompleteOn: aWorkSession system host ]).
	aStatus := self startupStatusOf: aWorkSession.
	theFacts startupStatus: aStatus.
	self
		addImageFactsTo: theFacts
		status: aStatus
		for: aWorkSession.
	self addCrashFactsTo: theFacts for: aWorkSession.
	self addPortFactsTo: theFacts for: aWorkSession.
	self addInstallationFactsTo: theFacts for: aWorkSession.
	self addAgentFactsTo: theFacts for: aWorkSession.
	^ theFacts
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> forkProbeOf: aWorkSession [
	| aBlock aProcess |
	aBlock := [ [ self
			protect: [ self probe: aWorkSession ]
			in: 'probe ' , aWorkSession name asString ]
			ensure: [ (probeMutex
					critical: [ probesInFlight removeKey: aWorkSession ifAbsent: [ nil ].
						(self probesAgain remove: aWorkSession ifAbsent: [ nil ]) notNil ])
					ifTrue: [ self forkProbeOf: aWorkSession ] ] ].
	aProcess := self system scheduler
			backgroundProcessFor: aBlock
			named: 'GtL probe ' , aWorkSession name asString.
	aProcess ifNil: [ ^ aBlock value ].
	probeMutex
		critical: [ probesInFlight at: aWorkSession put: aProcess -> DateAndTime now ].
	aProcess resume
]

{ #category : 'gt-extensions' }
GtLWorkbenchMonitor >> gtMonitorFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Monitor';
		priority: 10;
		question: 'Is the background monitor running, when did it last probe, and what failed recently?';
		items: [ {'Running' -> self isRunning.
				'Ticks' -> ticks.
				'Last probe' -> lastProbe.
				'Probe period' -> workbench settings monitorPeriod.
				'Transcript period' -> workbench settings transcriptPeriod} , errors asArray ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 180;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		updateWhen: GtLWorkbenchMonitorChanged in: [ workbench announcer ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> hasProbesInFlight [
	^ probeMutex critical: [ probesInFlight notEmpty ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> imagePulseOf: aWorkSession [
	^ [ GtLImagePulse readFromDirectory: aWorkSession directory ]
		on: Error
		do: [ :anError | 
			self
				noteError: 'pulse of ' , aWorkSession name asString , ' unreadable: '
						, anError messageText asString.
			nil ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> imageStateOf: anIdentity status: aStartupStatus [
	anIdentity ifNil: [ ^ nil ].
	(aStartupStatus notNil
		and: [ aStartupStatus identity notNil
				and: [ aStartupStatus identity isSameProcessAs: anIdentity ] ])
		ifTrue: [ ^ aStartupStatus state asSymbol ].
	^ #starting
]

{ #category : 'installations' }
GtLWorkbenchMonitor >> imagesRunningFrom: aDirectory [
	"The VMs the last probe saw running from aDirectory (lock, open .image/.changes, cwd + relative argv), nil before its first probe. Asking adds aDirectory to the probed installations: validation reads this cached fact, never the OS."

	^ self installationClaims at: aDirectory fullName ifAbsentPut: [ nil ]
]

{ #category : 'installations' }
GtLWorkbenchMonitor >> installationClaims [
	^ installationClaims ifNil: [ installationClaims := Dictionary new ]
]

{ #category : 'agents' }
GtLWorkbenchMonitor >> isCancelIn: aRunModeLiveness of: aRun [
	"Whether the latest prompt that ended since the previous probe is one the user cancelled (in the ACP tab)."

	^ aRunModeLiveness completedPrompts notNil
		and: [ aRunModeLiveness stopReason = 'cancelled'
				and: [ (self seenCompletedPrompts at: aRun launchId ifAbsent: [ nil ])
						ifNil: [ false ]
						ifNotNil: [ :aSeenCount | aRunModeLiveness completedPrompts > aSeenCount ] ] ]
]

{ #category : 'running' }
GtLWorkbenchMonitor >> isProbeDue [
	^ lastProbe isNil
		or: [ self system now - lastProbe >= workbench settings monitorPeriod ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> isProbing: aWorkSession [
	^ probeMutex critical: [ probesInFlight includesKey: aWorkSession ]
]

{ #category : 'resources' }
GtLWorkbenchMonitor >> isResourceMeasureDue [
	^ lastResourceMeasure isNil
		or: [ self system now - lastResourceMeasure >= self resourcePeriod ]
]

{ #category : 'testing' }
GtLWorkbenchMonitor >> isRunning [
	^ running and: [ process notNil and: [ process isTerminated not ] ]
]

{ #category : 'private' }
GtLWorkbenchMonitor >> isStale: aStartupStatus of: anIdentity [
	"A status file of another VM, such as one a heartbeat restored from a snapshot wrote, says nothing about the live image."

	^ anIdentity notNil
		and: [ aStartupStatus notNil
				and: [ aStartupStatus identity notNil
						and: [ (aStartupStatus identity isSameProcessAs: anIdentity) not ] ] ]
]

{ #category : 'agents' }
GtLWorkbenchMonitor >> isTurnEndIn: aRunModeLiveness of: aRun in: aWorkSession [
	"Whether a run mode that tells whether the agent works (ACP) reports that the agent ended a turn of aRun since the previous probe. An agent image that counts the prompts that ended says it: more than at the previous probe, the latest with a stop reason other than cancelled (a cancelled prompt is an interrupted turn); at the first probe (after a restart of the workbench image), any, while the session does not prompt and aRun has not ended a turn since it was asked; a session that prompts gives the count of the next probe. An older one only says whether the session prompts: it stopped prompting since the previous probe, or aRun was asked, the chat of the transcript shows the turn of that prompt and aRun has not ended a turn since."

	| aConversation aChat |
	aRunModeLiveness completedPrompts
		ifNotNil: [ :aCount | 
			^ aRunModeLiveness isLatestStopReasonATurnEnd
				and: [ (self seenCompletedPrompts at: aRun launchId ifAbsent: [ nil ])
						ifNil: [ aCount > 0
								and: [ aRunModeLiveness isWorking = false and: [ aRun isTurnEndedSinceAsked not ] ] ]
						ifNotNil: [ :aSeenCount | aCount > aSeenCount ] ] ].
	aRunModeLiveness isWorking = false ifFalse: [ ^ false ].
	(aWorkSession latestProbe notNil
		and: [ aWorkSession latestProbe agentLiveness notNil
				and: [ aWorkSession latestProbe agentLiveness isWorking = true ] ])
		ifTrue: [ ^ true ].
	(aRun isAsked and: [ aRun isTurnEndedSinceAsked not ]) ifFalse: [ ^ false ].
	aConversation := (aWorkSession agent conversationOf: aRun) ifNil: [ ^ false ].
	aChat := aConversation liveChat ifNil: [ ^ false ].
	^ aChat
		critical: [ (aConversation lastAgentTurnIn: aChat)
				ifNil: [ false ]
				ifNotNil: [ :aTurn | aRun isTurnOfLatestPrompt: aTurn ] ]
]

{ #category : 'identities' }
GtLWorkbenchMonitor >> lastIdentityScans [
	"The launch ids of the runs that ended without an id and got their one last scan."

	^ lastIdentityScans ifNil: [ lastIdentityScans := Set new ]
]

{ #category : 'ports' }
GtLWorkbenchMonitor >> lastListeningPorts [
	"The ports of the workbench's ranges, and the claimed ports outside them, that the last probe saw listening. Request validation reads them instead of probing in the UI or MCP process."

	^ listeningPorts ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkbenchMonitor >> lastProbe [
	^ lastProbe
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> liveIdentityOf: aWorkSession status: aStartupStatus [
	"The first live claim of the work session's own VM: its status file first, then the VM it recorded at spawn or the installation's lock written for its folder (before the status says ready). A VM of another work session on a shared installation is not mine, nor the VM of the folder a copied folder came from."

	| aProcessService |
	aProcessService := self system host processes.
	(aWorkSession descriptorNamesAnotherFolder not
		and: [ aStartupStatus notNil
				and: [ aStartupStatus identity notNil
						and: [ aStartupStatus identity isAliveIn: aProcessService ] ] ])
		ifTrue: [ ^ aStartupStatus identity ].
	^ aWorkSession imageController myLiveClaims
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theClaims | theClaims first value ]
]

{ #category : 'resources' }
GtLWorkbenchMonitor >> measureResources [
	lastResourceMeasure := self system now.
	workbench workSessions
		do: [ :each | 
			each isBusy
				ifFalse: [ self
						protect: [ self measureResourcesOf: each ]
						in: 'resources of ' , each name asString ] ]
]

{ #category : 'resources' }
GtLWorkbenchMonitor >> measureResourcesOf: aWorkSession [
	"The disk usage is the result of the du started at the previous measurement: du of a local build takes seconds, so it runs as a long command, never a short one."

	(aWorkSession directory notNil and: [ aWorkSession directory exists ])
		ifFalse: [ ^ self ].
	aWorkSession
		resources: (GtLWorkSessionResources
				rss: (self rssKilobytesOf: aWorkSession)
				disk: (self previousDiskKilobytesOf: aWorkSession)
				at: self system now).
	self startDiskUsageOf: aWorkSession
]

{ #category : 'resources' }
GtLWorkbenchMonitor >> measurementsDirectoryOf: aWorkSession [
	"The monitor's own files live under measurements/, never inside a session folder."

	^ workbench layout measurementsDirectory / aWorkSession name
]

{ #category : 'transcripts' }
GtLWorkbenchMonitor >> moveSameSecondTurnEndIn: aWorkSession [
	| isMoved |
	(aWorkSession isBusy or: [ aWorkSession descriptorFile isReadOnly ])
		ifTrue: [ ^ self ].
	isMoved := false.
	self
		protect: [ aWorkSession
				critical: [ isMoved := aWorkSession moveSameSecondTurnEndAfterItsPrompt ]
				ifLocked: [ nil ] ]
		in: 'turn end of ' , aWorkSession name asString.
	isMoved ifTrue: [ self announce: #agent of: aWorkSession ]
]

{ #category : 'transcripts' }
GtLWorkbenchMonitor >> noteBacklogOf: aConversation [
	aConversation transcriptReader
		ifNotNil: [ :aReader | 
			aReader remainingBytes > 0
				ifTrue: [ transcriptBacklog at: aConversation conversationId put: aReader remainingBytes ]
				ifFalse: [ transcriptBacklog removeKey: aConversation conversationId ifAbsent: [ nil ] ] ]
]

{ #category : 'agents' }
GtLWorkbenchMonitor >> noteCancelOf: aRun in: aWorkSession [
	"The transcript of an ACP session does not say that the user cancelled a prompt: the run notes the cancel of the turn of its latest prompt (GtLAgentRun>>#noteCancelOfLatestPromptIn:chat:). While the chat of its conversation is not made, the run keeps the cancel until it is (GtLAgentRun>>#notePendingCancel), as the monitor's tick never makes a chat."

	| aConversation aChat |
	aConversation := (aWorkSession agent conversationOf: aRun) ifNil: [ ^ self ].
	aChat := aConversation liveChat ifNil: [ ^ aRun notePendingCancel ].
	aChat critical: [ aRun noteCancelOfLatestPromptIn: aConversation chat: aChat ]
]

{ #category : 'running' }
GtLWorkbenchMonitor >> noteError: aString [
	errors addFirst: self system now -> aString.
	errors size > 20 ifTrue: [ errors removeLast ].
	self announceChange
]

{ #category : 'agents' }
GtLWorkbenchMonitor >> noteTurnEndIn: aRunModeLiveness of: aRun in: aWorkSession [
	"A turn end the run mode reports becomes an event of aRun, and a prompt the user cancelled interrupts its turn. The count of ended prompts it reports is kept only once that event is recorded, so that an event the work session's lock refused is recorded at the next probe; the count of a run that ended is forgotten."

	aRun hasEnded
		ifTrue: [ ^ self seenCompletedPrompts removeKey: aRun launchId ifAbsent: [ nil ] ].
	(self isCancelIn: aRunModeLiveness of: aRun)
		ifTrue: [ self noteCancelOf: aRun in: aWorkSession ].
	((self
		isTurnEndIn: aRunModeLiveness
		of: aRun
		in: aWorkSession)
		and: [ (self
				recordTurnEndOf: aRun
				reportedBy: aRunModeLiveness
				in: aWorkSession) not ]) ifTrue: [ ^ self ].
	aRunModeLiveness completedPrompts
		ifNotNil: [ :aCount | self seenCompletedPrompts at: aRun launchId put: aCount ]
]

{ #category : 'transcripts' }
GtLWorkbenchMonitor >> pendingTitleWrites [
	"The work sessions whose descriptor waits to be written for a changed agent title or agent colour."

	^ pendingTitleWrites ifNil: [ pendingTitleWrites := IdentitySet new ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> portsOfImagesNotResponding [
	^ (workbench workSessions
		select: [ :each | 
			each latestProbe notNil
				and: [ each latestProbe pulseNotRespondingReason notNil ] ])
		flatCollect: [ :each | each latestProbe listeningPorts ]
]

{ #category : 'resources' }
GtLWorkbenchMonitor >> previousDiskKilobytesOf: aWorkSession [
	| anExitFile anOutputFile |
	anExitFile := (self measurementsDirectoryOf: aWorkSession) / 'du.exit'.
	anOutputFile := (self measurementsDirectoryOf: aWorkSession) / 'du.out'.
	(anExitFile exists
		and: [ anExitFile contents trimBoth = '0' and: [ anOutputFile exists ] ])
		ifFalse: [ ^ aWorkSession resources
				ifNotNil: [ :theResources | theResources diskKilobytes ] ].
	^ anOutputFile contents substrings
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theWords | theWords first asInteger ]
]

{ #category : 'printing' }
GtLWorkbenchMonitor >> printOn: aStream [
	aStream
		nextPutAll: 'Monitor ';
		nextPutAll: (self isRunning ifTrue: [ 'running' ] ifFalse: [ 'stopped' ]);
		nextPutAll: ', ';
		print: ticks;
		nextPutAll: ' ticks'
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> probe: aWorkSession [
	"The work session hears when the probe starts and ends, so an operation that ended before it started settles its end after it (GtLWorkSession>>#probeEnded:), also when the probe fails: then its status is stale (GtLWorkSessionStatus>>#isStale) until a probe reads its facts, and a whenEnded: block sees that. A row held by an operation of another workbench image reads its journal again first, so it is busy no longer than that operation."

	| aProbe |
	aWorkSession restoreAgainWhileRunningElsewhere.
	aProbe := aWorkSession probeLedger start.
	^ [ [ self readFactsOf: aWorkSession ]
		on: Error
		do: [ :anError | 
			aWorkSession probeLedger failed: anError description.
			anError pass ] ] ensure: [ aWorkSession probeEnded: aProbe ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> probeAll [
	lastProbe := self system now.
	self protect: [ workbench noteLease ] in: 'lease'.
	self probedWorkSessions
		do: [ :each | self protect: [ self probe: each ] in: 'probe ' , each name asString ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> probeAllInBackground [
	"The lease is noted first (each cycle). Each work session is probed in its own protected process at the background priority: a session whose channel or MCP hangs delays only itself, and a probe that outlives the probe timeout is stopped. The ports (probePortRange) are probed in one more such process."

	lastProbe := self system now.
	self protect: [ workbench noteLease ] in: 'lease'.
	self stopProbesOlderThan: workbench settings probeTimeout.
	self probedWorkSessions
		do: [ :each | (self isProbing: each) ifFalse: [ self forkProbeOf: each ] ].
	self probePortRangeInBackground
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> probeAtTheNextTick [
	"Work sessions read again from disk have no facts yet: the next tick probes them, whatever the probe period."

	lastProbe := nil
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> probeInBackground: aWorkSession [
	"A probe in flight may have read the work session before the change that asks for this one: then it probes once more when that one ended."

	| isInFlight |
	isInFlight := probeMutex
			critical: [ (probesInFlight includesKey: aWorkSession)
					and: [ self probesAgain add: aWorkSession.
						true ] ].
	isInFlight ifFalse: [ self forkProbeOf: aWorkSession ]
]

{ #category : 'installations' }
GtLWorkbenchMonitor >> probeInstallations [
	self installationClaims keys copy
		do: [ :aPath | 
			| aDirectory |
			aDirectory := workbench layout root fileSystem referenceTo: aPath.
			self installationClaims
				at: aPath
				put: ((GtLImageInstallation new directory: aDirectory)
						liveClaimsWith: self system host processes) asArray ]
]

{ #category : 'ports' }
GtLWorkbenchMonitor >> probePortRange [
	"Every port of the ranges and the claimed ports outside them (GtLPortAllocator>>#portsToProbe). A port of an image that does not respond is not connected to: the image cannot close what it accepts, and every connection uses up its external semaphores until it fails."

	| theUnanswered |
	theUnanswered := self portsOfImagesNotResponding asSet.
	listeningPorts := (workbench portAllocator portsToProbe
			select: [ :each | 
				(theUnanswered includes: each)
					or: [ self system portProbe isListening: each ] ]) asSet
]

{ #category : 'ports' }
GtLWorkbenchMonitor >> probePortRangeInBackground [
	| aBlock |
	(portRangeProbe notNil and: [ portRangeProbe isTerminated not ])
		ifTrue: [ ^ self ].
	aBlock := [ self protect: [ self probePortRange ] in: 'probe of the ports'.
		self protect: [ self probeInstallations ] in: 'probe of the copy sources' ].
	portRangeProbe := self system scheduler
			backgroundProcessFor: aBlock
			named: 'GtL probe of the ports'.
	portRangeProbe ifNil: [ ^ aBlock value ].
	portRangeProbe resume
]

{ #category : 'private' }
GtLWorkbenchMonitor >> probedWorkSessions [
	"A row whose Create has not written its session.json yet has nothing to probe. Its first probe would change every fact of its target while the Create is admitted, and refuse the Create as stale. A row whose session.json went away from outside is probed: the crash of its image is seen."

	^ workbench workSessions reject: [ :each | each isBeingCreated ]
]

{ #category : 'private' }
GtLWorkbenchMonitor >> probesAgain [
	"The work sessions to probe once more when their probe in flight ended."

	^ probesAgain ifNil: [ probesAgain := IdentitySet new ]
]

{ #category : 'running' }
GtLWorkbenchMonitor >> protect: aBlock in: aString [
	^ aBlock
		on: Error
		do: [ :anError | 
			self noteError: aString , ': ' , anError messageText asString.
			nil ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> pulseNotRespondingReasonOf: aPulse identity: anIdentity at: aTime [
	"Only a silent pulse asks the OS: no Smalltalk runs then, and the process state tells stopped, busy at the timer's priority and blocked in a call apart."

	| aLimit |
	aLimit := workbench settings unresponsiveAfter.
	(aPulse isSilentAt: aTime after: aLimit)
		ifFalse: [ ^ aPulse problemAt: aTime after: aLimit ].
	^ (self system host processes osStateOf: anIdentity)
		ifNil: [ aPulse problemAt: aTime after: aLimit ]
		ifNotNil: [ :anOsState | (aPulse silenceTextAt: aTime) , ': ' , anOsState silenceText ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> readFactsOf: aWorkSession [
	"Only the lease holder re-marks the worlds of an image: a reader never changes what the holder's images show. Each fact that changed is noted on the work session's target, so a plan judged before the change is refused as stale, with the name of the fact."

	| theFacts theChanges |
	theFacts := self factsFor: aWorkSession.
	theChanges := theFacts changedFactNamesFrom: aWorkSession latestProbe.
	aWorkSession probeLedger latestProbe: theFacts.
	theChanges
		do: [ :each | aWorkSession operationTarget recordChangeOfFact: each ].
	aWorkSession observeState.
	aWorkSession workbench mayWrite
		ifTrue: [ aWorkSession imageController remarkWorldsIfChanged ].
	theChanges ifNotEmpty: [ aWorkSession announceAspect: #status ].
	^ aWorkSession status
]

{ #category : 'transcripts' }
GtLWorkbenchMonitor >> readTranscripts [
	"At most transcriptChunksPerTick chunks per conversation and tick: a first read of a big transcript is spread over ticks and never delays hooks or probes, and a chat asked for after the first reads catches up in its own process, not in the tick (GtLTranscriptChat>>#buildInTheBackground). A turn end of the same second as the prompt after it may belong after it (GtLWorkSession>>#moveSameSecondTurnEndAfterItsPrompt). A changed agent title or agent colour is persisted, never into a busy work session: the write waits until its operation ended."

	workbench workSessions
		do: [ :aWorkSession | 
			aWorkSession agent conversations
				do: [ :aConversation | 
					| aTitle hasNewColor |
					aTitle := aConversation title.
					(self
						protect: [ aWorkSession
								readTranscriptOf: aConversation
								maxChunks: workbench settings transcriptChunksPerTick ]
						in: 'transcript of ' , aWorkSession name asString) = true
						ifTrue: [ self announce: #activity of: aWorkSession.
							hasNewColor := aWorkSession adoptAgentColorOf: aConversation.
							(hasNewColor or: [ aConversation title ~= aTitle ])
								ifTrue: [ self pendingTitleWrites add: aWorkSession ] ].
					self noteBacklogOf: aConversation ].
			self moveSameSecondTurnEndIn: aWorkSession.
			self writePendingTitleOf: aWorkSession ]
]

{ #category : 'agents' }
GtLWorkbenchMonitor >> recordEndOf: aRun in: aWorkSession [
	"A started run whose process is gone ended without a SessionEnd hook (a crash, a closed terminal): the monitor writes that end, never into a busy work session."

	(aWorkSession isBusy or: [ aWorkSession descriptorFile isReadOnly ])
		ifTrue: [ ^ self ].
	(aWorkSession spec runMode capabilities at: #hasProcess ifAbsent: [ false ])
		ifFalse: [ ^ self ].
	aWorkSession
		critical: [ aRun endBecause: 'the agent process is gone' at: self system now.
			aWorkSession writeDescriptor ]
		ifLocked: [ nil ]
]

{ #category : 'agents' }
GtLWorkbenchMonitor >> recordTurnEndOf: aRun reportedBy: aRunModeLiveness in: aWorkSession [
	"The end of a turn that only the run mode saw (an ACP session ended a prompt) becomes an event of aRun, as a Stop hook would, with the stop reason when the run mode reports it, so that the turn keeps its answer after the agent ends. Answers whether it was recorded: a read-only or locked work session refuses it."

	| isRecorded |
	aWorkSession descriptorFile isReadOnly ifTrue: [ ^ false ].
	isRecorded := (aWorkSession
			critical: [ aWorkSession
					consumeAgentEvent: ((GtLAgentEvent
							launchId: aRun launchId
							kind: #turnEnded
							time: self system now)
							detail: (aRunModeLiveness stopReason
									ifNil: [ 'the ACP session ended its turn' ]
									ifNotNil: [ :aReason | 'the ACP session ended its turn (' , aReason , ')' ]);
							yourself).
				true ]
			ifLocked: [ false ]) == true.
	isRecorded ifTrue: [ self announce: #agent of: aWorkSession ].
	^ isRecorded
]

{ #category : 'resources' }
GtLWorkbenchMonitor >> resourcePeriod [
	^ workbench settings monitorPeriod * 12
]

{ #category : 'resources' }
GtLWorkbenchMonitor >> rssKilobytesOf: aWorkSession [
	(aWorkSession latestProbe notNil and: [ aWorkSession latestProbe imageAlive ])
		ifFalse: [ ^ nil ].
	aWorkSession imageController identity ifNil: [ ^ nil ].
	^ self system host processes
		residentKilobytesOf: aWorkSession imageController identity
]

{ #category : 'agents' }
GtLWorkbenchMonitor >> seenCompletedPrompts [
	"For each ACP run's launch id that has not ended, how many of its prompts had ended at the latest turn end I recorded or saw."

	^ seenCompletedPrompts ifNil: [ seenCompletedPrompts := Dictionary new ]
]

{ #category : 'initialization' }
GtLWorkbenchMonitor >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	running := false.
	errors := OrderedCollection new.
	ticks := 0.
	probesInFlight := Dictionary new.
	probeMutex := Mutex new.
	transcriptBacklog := Dictionary new
]

{ #category : 'signals' }
GtLWorkbenchMonitor >> signalCycleWriting: aBoolean [
	"A probe cycle: the workbench's Beacon log follows its setting, then a cycle signal."

	workbench beaconLog applySetting.
	workbench beaconLog
		emit: (GtLMonitorCycleSignal
				key: 'monitor'
				event: 'cycle'
				data: (Dictionary new
						at: 'tick' put: ticks;
						at: 'writes' put: aBoolean;
						at: 'workSessions' put: workbench workSessions size;
						at: 'errors' put: self errors size;
						yourself))
]

{ #category : 'running' }
GtLWorkbenchMonitor >> start [
	self isRunning ifTrue: [ ^ self ].
	workbench deactivationReason
		ifNotNil: [ :aReason | ^ self noteError: 'monitor not started: ' , aReason ].
	running := true.
	workbench lease startRenewing.
	process := [ [ running ]
			whileTrue: [ self protect: [ self tick ] in: 'tick'.
				(Delay forMilliseconds: workbench settings transcriptPeriod asMilliSeconds)
					wait ] ]
			forkAt: workbench settings backgroundPriority
			named: 'GtL workbench monitor'
]

{ #category : 'resources' }
GtLWorkbenchMonitor >> startDiskUsageOf: aWorkSession [
	| aDirectory |
	aDirectory := self system host
			ensureFolder: (self measurementsDirectoryOf: aWorkSession).
	self system host processes
		startLong: ((self system host files diskUsageCommandOf: aWorkSession directory)
				logFile: aDirectory / 'du.out';
				yourself)
		exitCodeFile: aDirectory / 'du.exit'
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> startupStatusOf: aWorkSession [
	aWorkSession directory ifNil: [ ^ nil ].
	^ [ GtLStartupStatus readFromDirectory: aWorkSession directory ]
		on: Error
		do: [ :anError | nil ]
]

{ #category : 'running' }
GtLWorkbenchMonitor >> stop [
	"Every process is terminated through the one guard (GtLProcessTerminator class>>#terminate:), outside my probe mutex, which a probe's unwinding takes: a terminate waits for that unwinding. A probe that a timeout terminated and whose unwinding still runs, in its work session's lock say, is not terminated again: a second terminate would cut its unwinding short."

	| theProbes |
	running := false.
	workbench lease stopRenewing.
	process ifNotNil: [ :aProcess | GtLProcessTerminator terminate: aProcess ].
	process := nil.
	theProbes := probeMutex
			critical: [ | theProcesses |
				self probesAgain removeAll.
				theProcesses := probesInFlight values collect: [ :each | each key ].
				probesInFlight removeAll.
				theProcesses ].
	theProbes do: [ :each | GtLProcessTerminator terminate: each ]
]

{ #category : 'probing' }
GtLWorkbenchMonitor >> stopProbesOlderThan: aDuration [
	"A probe that outlived aDuration is terminated once (GtLProcessTerminator class>>#terminate:); it stays in flight until its unwinding ended, and a later call, in another process too, neither terminates it again nor notes its timeout again."

	| theStale |
	theStale := probeMutex
			critical: [ probesInFlight associations
					select: [ :each | DateAndTime now - each value value > aDuration ] ].
	theStale
		do: [ :each | 
			(GtLProcessTerminator terminate: each value key)
				ifTrue: [ self noteError: 'probe of ' , each key name asString , ' timed out' ] ]
]

{ #category : 'accessing' }
GtLWorkbenchMonitor >> system [
	^ workbench system
]

{ #category : 'identities' }
GtLWorkbenchMonitor >> takesTheLastIdentityScanOf: aWorkSession [
	"A run that ended before its id was found (a short run, whose agent wrote its files late) is scanned once more after its end, and only once."

	| aRun |
	aRun := aWorkSession agent runAwaitingCapturedIdentity ifNil: [ ^ false ].
	aRun hasEnded ifFalse: [ ^ false ].
	(self lastIdentityScans includes: aRun launchId) ifTrue: [ ^ false ].
	self lastIdentityScans add: aRun launchId.
	^ true
]

{ #category : 'running' }
GtLWorkbenchMonitor >> tick [
	"Hook records, captured ids and transcripts on every tick, probes and the trash sweep on their own cadence, resources every minute. A workbench image that does not hold the lease watches but writes nothing: no records consumed, no ids captured, no measurements, no sweep. The lease has its own renewal process while the monitor runs; a monitor driven tick by tick renews it here."

	| mayWrite isProbeDue |
	ticks := ticks + 1.
	isProbeDue := self isProbeDue.
	(isProbeDue and: [ workbench lease isRenewing not ])
		ifTrue: [ workbench lease renew ].
	mayWrite := workbench mayWrite.
	mayWrite
		ifTrue: [ self consumeRegistry.
			self captureIdentities ].
	self readTranscripts.
	isProbeDue
		ifTrue: [ self probeAllInBackground.
			mayWrite
				ifTrue: [ self
						protect: [ workbench sweepTrash do: [ :each | self noteError: each ] ]
						in: 'trash sweep' ] ].
	(mayWrite and: [ self isResourceMeasureDue ]) ifTrue: [ self measureResources ].
	isProbeDue ifTrue: [ self signalCycleWriting: mayWrite ].
	self announceChange
]

{ #category : 'accessing' }
GtLWorkbenchMonitor >> ticks [
	^ ticks
]

{ #category : 'accessing' }
GtLWorkbenchMonitor >> workbench [
	^ workbench
]

{ #category : 'transcripts' }
GtLWorkbenchMonitor >> writePendingTitleOf: aWorkSession [
	((self pendingTitleWrites includes: aWorkSession)
		and: [ aWorkSession isBusy not ]) ifFalse: [ ^ self ].
	self pendingTitleWrites remove: aWorkSession.
	self
		protect: [ aWorkSession writeDescriptor ]
		in: 'activity snapshot of ' , aWorkSession name asString
]
