"
I am the activation of one workbench in this image: I start it (the lease, a scan of its work sessions, the monitor) and stop it, with the image or on request.

My class side is the entry point for scripts and for turning the workbench on and off. {{gtMethod:GtLWorkbenchActivation class>>#workbench}} answers the image's own workbench, activated, or signals {{gtClass:GtLWorkbenchNotActivated}} with the reason. {{gtMethod:GtLWorkbenchActivation class>>#enable}}, {{gtMethod:GtLWorkbenchActivation class>>#enableIn:}} (on a folder of the user's choice) and {{gtMethod:GtLWorkbenchActivation class>>#disable}} change the image's setting, kept by {{gtMethod:GtLWorkbenchActivation class>>#enablement}} ({{gtClass:GtLWorkbenchEnablement}}); {{gtMethod:GtLWorkbenchActivation class>>#root}} and rootChoice say which folder the image's workbench uses and what decided it. A workbench a script made on another root is started with {{gtMethod:GtLWorkbenchActivation class>>#activate:}} and stopped with deactivate:.

While the workbench is enabled, my class side is a SessionManager handler. At image start it activates the image's workbench. At quit it applies the quit policy ({{gtMethod:GtLWorkbenchActivation>>#applyQuitPolicy}}): running work sessions keep running and the next start adopts them, unless the settings stop them at every quit or at the next one only; then Stop all runs, also when turning off the next-quit-only setting fails, which the monitor's errors say.

Every entry point goes through {{gtMethod:GtLWorkbenchActivation>>#startUp}}. It refuses with the reason when gt4llm lacks the session reading layer, the workbench's baseline is not loaded or the host cannot replace files atomically, and it activates nothing in an agent image ({{gtMethod:GtLWorkbenchActivation>>#shouldManageSessions}}): one started with `GTL_WORK_SESSION_DESCRIPTOR` naming its descriptor ({{gtMethod:GtLWorkSessionDescriptor class>>#markerVariable}}), or one inside a work session folder, also when its descriptor cannot be read.

The Coder of my class has the ""Workbench enabled"" toggle, the ""Workbench folder…"" dropdown and the Enablement view.
"
Class {
	#name : 'GtLWorkbenchActivation',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'imageDirectory',
		'environmentVariables',
		'vmSession'
	],
	#classInstVars : [
		'enablement',
		'lastError',
		'announcer'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'scripting' }
GtLWorkbenchActivation class >> activate: aWorkbench [
	"A workbench a script made on another root (GtLWorkbench root:system:) gets the lease, a scan and the monitor, without which nothing probes its work sessions; the image's own workbench goes through its enablement. Answers aWorkbench, or signals GtLWorkbenchNotActivated with the reason, also when another live workbench image holds that root."

	^ self activatedThrough: (self entryGateOf: aWorkbench)
]

{ #category : 'private' }
GtLWorkbenchActivation class >> activatedThrough: aGate [
	"Another live workbench image may hold the root's lease: then the workbench answered is not active, and a script would meet read-only refusals one by one."

	| aWorkbench |
	aWorkbench := aGate activatedWorkbench
			ifNil: [ ^ GtLWorkbenchNotActivated signal: aGate notActivatedReason ].
	aWorkbench isActive
		ifFalse: [ ^ GtLWorkbenchNotActivated signal: aWorkbench notActivatedReason ].
	^ aWorkbench
]

{ #category : 'announcing' }
GtLWorkbenchActivation class >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'scripting' }
GtLWorkbenchActivation class >> deactivate: aWorkbench [
	"Ends what activate: started on another root: the workbench MCP tools service stops, the quit policy runs (the work sessions keep running unless the workbench's settings say to stop them), the monitor stops and the lease is released; activate: lifts it again. Answers what a Stop all of the quit policy left behind, nothing when the policy leaves the work sessions running. The image's own workbench is disabled instead (disable)."

	(self enablement decidesAbout: aWorkbench)
		ifTrue: [ ^ self
				error: 'the image''s own workbench is not deactivated by a script: GtLWorkbenchActivation disable disables it' ].
	^ (self enablement newActivationOn: aWorkbench)
		deactivateBecause: 'deactivated by a script: GtLWorkbenchActivation activate: activates it again'
		cancellingOperations: false
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> disable [
	"Stops the workbench MCP tools service and the monitor, applies the quit policy (the work sessions keep running unless the settings say to stop them), releases the root, unregisters the startup handler and hides the Start card in every open world. Refused while operations run, or while a disabling runs; answers at once when already disabled. Answers what is left running."

	^ self enablement disable
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> disableFromToggle: aToggle [
	"Never in the UI process: the quit policy may stop every work session and wait for them."

	self isEnabled ifFalse: [ ^ aToggle label: self enabledToggleLabel ].
	aToggle
		label: 'Disabling the workbench…';
		disable.
	(GtLWorkbenchDisabling of: self enablement stoppingOperations: false)
		runInBackgroundThen: [ :aDisabling | 
			BlTaskAction
				enqueueElement: aToggle
				action: [ self show: aDisabling endedIn: aToggle ] ]
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> disableStoppingOperations [
	^ self enablement disableStoppingOperations
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> enable [
	"Registers the startup handler, activates the image's workbench and shows the Start card in every open world. Refused while a disabling runs. Answers the activated workbench, or nil in an agent image."

	^ self enablement enable
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> enableAtNextStart [
	^ self enablement enableAtNextStart
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> enableFromToggle: aToggle [
	"Never in the UI process: activating scans the work sessions and writes the workbench agent's folder."

	self isEnabled ifTrue: [ ^ aToggle label: self enabledToggleLabel ].
	self enablement isDisabling
		ifTrue: [ ^ aToggle
				activated: false;
				label: 'Disabling the workbench…' ].
	aToggle
		label: 'Enabling the workbench…';
		disable.
	self enablement
		enableInBackgroundThen: [ :aFailureOrNil | 
			BlTaskAction
				enqueueElement: aToggle
				action: [ self show: aFailureOrNil enabledIn: aToggle ] ]
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> enableIn: aDirectoryOrPath [
	"Enables the workbench on the folder aDirectoryOrPath (a path or a folder reference), made when missing; the choice is saved with the image. Enabled on another folder, this switches: the workbench is disabled there and enabled on the new one, whose work sessions are read as usual; the old folder stays as it was. Refused with the reason (GtLWorkbenchRootRefused), with nothing changed, while work sessions of the current folder live or operations run, while GTL_WORKBENCH_ROOT names the folder, or while another live workbench image holds the new one."

	^ self enablement enableIn: aDirectoryOrPath
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> enabledToggleLabel [
	^ self isEnabled
		ifTrue: [ 'Workbench enabled' ]
		ifFalse: [ 'Workbench disabled' ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation class >> enablement [
	"The image's, saved with the image, unless an example put its own in place for its process."

	^ GtLWorkbenchEnablementVariable value
		ifNil: [ enablement ifNil: [ enablement := GtLWorkbenchEnablement new ] ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation class >> entryGateOf: aWorkbench [
	"What decides whether aWorkbench may be activated, answering activatedWorkbench and notActivatedReason: the image's enablement for its own workbench, an activation of its own for a workbench on another root."

	(self enablement decidesAbout: aWorkbench) ifTrue: [ ^ self enablement ].
	^ self enablement newActivationOn: aWorkbench
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> gtEnabledToggleFor: anAction [
	<gtClassAction>
	^ anAction toggle
		label: self enabledToggleLabel;
		tooltip: 'Enables or disables the workbench in this image, in the background. Disabling is refused while operations run, and then shows what it left running: the work sessions keep running unless the quit policy stops them';
		priority: 10;
		isActivated: [ self isEnabled ];
		activatedAction: [ :aToggle | self enableFromToggle: aToggle ];
		deactivatedAction: [ :aToggle | self disableFromToggle: aToggle ]
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> gtEnablementFor: aView [
	<gtClassView>
	^ (self enablement gtOverviewFor: aView)
		title: 'Enablement';
		priority: 5
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> gtWorkbenchFolderFor: anAction [
	<gtClassAction>
	| anEnablement |
	anEnablement := self enablement.
	^ anAction dropdown
		label: 'Workbench folder…';
		tooltip: 'The folder of the workbench: enable it on a folder of your choice, saved with the image, or, while it is enabled, switch to another folder. The toggle enables on the folder in use';
		priority: 11;
		id: #'workbench-folder';
		content: [ :anActionElement :aTargetElement :anExplicitMenu | GtLWorkbenchRootFormElement enablement: anEnablement ]
]

{ #category : 'class initialization' }
GtLWorkbenchActivation class >> initialize [
	self enablement
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> isEnabled [
	^ self enablement isEnabled
]

{ #category : 'accessing' }
GtLWorkbenchActivation class >> lastError [
	"An error of the image start or quit that happened before a workbench could note it."

	^ lastError
]

{ #category : 'testing' }
GtLWorkbenchActivation class >> mayManageSessionsOf: aWorkbench [
	"Whether the entry gate (entryGateOf:) would let aWorkbench be activated in this image, asked without activating it: not while the image's own workbench is disabled or enabled only from the next start, and never in an agent image, unless an example gives its system the answer (GtLWorkbenchSystem>>#managesSessions:)."

	((self enablement decidesAbout: aWorkbench)
		and: [ self enablement offersTheWorkbench not ]) ifTrue: [ ^ false ].
	^ aWorkbench system
		managesSessionsOrRead: [ (self enablement newActivationOn: aWorkbench) shouldManageSessions ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation class >> requiredGtRelease [
	"The Glamorous Toolkit release the workbench needs: the first whose gt4llm has the session reading layer (Gt4Llm-AgentSessions) with the shared chat the Chat shows, every method of sessionLayerProtocol. The README and HOW-TO-WORK quote it, and so does the refusal of an activation on an older one (missingSessionLayerReason). It names the release once that release is known."

	^ 'a Glamorous Toolkit whose gt4llm has Gt4Llm-AgentSessions with its shared chat (GtLSessionChatElement>>#stopReachingTheEnd)'
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> root [
	"The folder of the image's workbench, enabled or not: GTL_WORKBENCH_ROOT at this image start, else the folder chosen with enableIn:, else ~/gt/workbench (or a client layout's root). rootChoice says what decided it."

	^ self enablement workbenchLayout root
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> rootChoice [
	^ self enablement rootChoice
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> show: aFailureOrNil enabledIn: aToggle [
	aToggle
		enable;
		label: self enabledToggleLabel;
		activated: self isEnabled.
	aFailureOrNil ifNotNil: [ :aFailure | aToggle phlow spawnObject: aFailure ]
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> show: aDisabling endedIn: aToggle [
	aToggle
		enable;
		label: self enabledToggleLabel;
		activated: self isEnabled.
	aToggle phlow spawnObject: aDisabling
]

{ #category : 'session management' }
GtLWorkbenchActivation class >> shutDown: isImageQuitting [
	(isImageQuitting and: [ self isEnabled ]) ifFalse: [ ^ self ].
	self enablement existingActivation
		ifNotNil: [ :anActivation | 
			[ anActivation shutDown ]
				on: Error
				do: [ :anError | lastError := 'quit: ' , anError messageText asString ] ]
]

{ #category : 'session management' }
GtLWorkbenchActivation class >> startUp: isImageStarting [
	(isImageStarting and: [ self isEnabled ]) ifFalse: [ ^ self ].
	[ self enablement
		resetAfterImageStart;
		activateAtImageStart ]
		on: Error
		do: [ :anError | lastError := 'startup: ' , anError messageText asString ]
]

{ #category : 'scripting' }
GtLWorkbenchActivation class >> workbench [
	"The entry point of scripts: the image's workbench, activated as the Start card activates it (the lease, a scan, the monitor), or GtLWorkbenchNotActivated with the reason while it is not enabled, enabled only from the next start, being disabled, in an agent image, or while another live workbench image holds its root."

	^ self activatedThrough: self enablement
]

{ #category : 'instance creation' }
GtLWorkbenchActivation class >> workbench: aWorkbench imageDirectory: aDirectory [
	^ self new setWorkbench: aWorkbench imageDirectory: aDirectory
]

{ #category : 'actions' }
GtLWorkbenchActivation >> activatedWorkbench [
	"The one gate of the entry points that activate a workbench: the image startup, the Start card, the workbench MCP tools and the workbench MCP tools service. An agent image, or a copy of one, activates nothing and answers nil."

	^ self startUp ifTrue: [ workbench ] ifFalse: [ nil ]
]

{ #category : 'running' }
GtLWorkbenchActivation >> applyQuitPolicy [
	"Answers what is left after Stop all; nothing when the policy leaves the work sessions running. The policy is the person's standing choice: it confirms its own shutdowns (GtLStopAll>>#beConfirmedByTheQuitPolicy). The one-shot override is turned off only once Stop all has run, so a quit cut meanwhile (an error, an image that dies) leaves it on for the next quit. When settings.json cannot be written the override stays on, and the monitor's errors say why."

	| aStopAll theLeft |
	workbench settings shouldStopWorkSessionsAtQuit ifFalse: [ ^ #() ].
	aStopAll := (GtLStopAll workbench: workbench)
			beConfirmedByTheQuitPolicy;
			yourself.
	theLeft := aStopAll run left.
	(workbench writeSettings: {#stopAllAtNextQuit -> false} asDictionary)
		ifNotNil: [ :aReason | 
			workbench monitor
				noteError: 'the quit policy could not turn off Stop work sessions at the next quit only: '
						, aReason ].
	^ theLeft
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> baselineClassName [
	^ GtLWorkbenchPackages baselineName
]

{ #category : 'running' }
GtLWorkbenchActivation >> cancelRunningOperations [
	"As Stop all does, and bounded by its timeout: the operations of the work sessions and the one of the workbench target. An operation that has not ended by then is refused at its next step by the deactivated workbench."

	| theOperations |
	theOperations := self runningOperations.
	theOperations do: [ :each | each cancel ].
	workbench operationEnvironment
		waitForTheEndsOf: theOperations
		within: workbench settings stopAllTimeout
]

{ #category : 'running' }
GtLWorkbenchActivation >> deactivateBecause: aReason cancellingOperations: aBoolean [
	"What quitting does (shutDown), after the workbench MCP tools service stops; its port stays in the settings, so the next activation serves it again. From the start only the quit policy's shutdowns are admitted; at the end the workbench refuses to act until it is activated again, also when a step failed. Answers what the quit policy left running."

	^ [ workbench beginDeactivation.
	aBoolean ifTrue: [ self cancelRunningOperations ].
	workbench stopWorkbenchMcpToolsServiceKeepingItsPort.
	self shutDown ] ensure: [ workbench deactivateBecause: aReason ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> environmentVariables [
	"The variables the enablement gave (GtLWorkbenchEnablement>>#environmentVariables, the one holder); none when none were given."

	^ environmentVariables ifNil: [ Dictionary new ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> environmentVariables: aDictionary [
	environmentVariables := aDictionary
]

{ #category : 'instance creation' }
GtLWorkbenchActivation >> forWorkbench: aWorkbench [
	"The same image directory and environment, for the image's workbench on another root."

	^ self copy
		setWorkbench: aWorkbench imageDirectory: imageDirectory;
		yourself
]

{ #category : 'views' }
GtLWorkbenchActivation >> gtActivationFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Activation';
		priority: 5;
		question: 'Which workbench and root does this activation run, from which image folder and VM session, is its lease held and does its monitor run?';
		items: [ {'Workbench' -> workbench.
				'Root' -> workbench layout root.
				'Image folder' -> imageDirectory.
				'VM session' -> (vmSession ifNotNil: [ :aSession | aSession id asString ]).
				'From an earlier VM session' -> self isFromAnEarlierSession.
				'Lease' -> workbench lease.
				'Monitor running' -> workbench monitor isRunning.
				'Environment variables' -> environmentVariables} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 180;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> imageDirectory [
	^ imageDirectory
]

{ #category : 'testing' }
GtLWorkbenchActivation >> isFromAnEarlierSession [
	^ vmSession ~~ Smalltalk session
]

{ #category : 'testing' }
GtLWorkbenchActivation >> markedDescriptor [
	"The descriptor the workbench image named in the environment when it started this image, or nil."

	^ (self environmentVariables
		at: GtLWorkSessionDescriptor markerVariable
		ifAbsent: [ nil ])
		ifNotNil: [ :aPath | 
			GtLWorkSessionDescriptor
				readFromDirectory: (imageDirectory fileSystem referenceTo: aPath) parent ]
]

{ #category : 'testing' }
GtLWorkbenchActivation >> missingBaselineReason [
	"Why the workbench cannot be activated in this image, or nil: its packages were loaded without its baseline, as from Tonel folders that leave it out, and the baseline is what names its packages (GtLWorkbenchPackages). So the activation says it once, before the first creation or validation would fail on it."

	(Smalltalk globals includesKey: self baselineClassName) ifTrue: [ ^ nil ].
	^ 'The Agent Workbench was loaded without its baseline '
		, self baselineClassName
		, ': load it with the baseline, with Metacello or from the folder '
		, self baselineClassName , ' of the export.'
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> missingSessionLayerProtocol [
	"The parts of sessionLayerProtocol this image's gt4llm lacks, as Class>>#selector texts."

	^ (self sessionLayerProtocol
		reject: [ :each | 
			| aName aClass |
			aName := each key asString.
			aClass := Smalltalk globals
					at: (aName copyReplaceAll: ' class' with: '') asSymbol
					ifAbsent: [ nil ].
			aClass notNil
				and: [ ((aName endsWith: ' class') ifTrue: [ aClass class ] ifFalse: [ aClass ])
						includesSelector: each value ] ])
		collect: [ :each | each key asString , '>>#' , each value ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> missingSessionLayerReason [
	"Why the workbench cannot be activated in this image, or nil: it reads agent sessions through gt4llm's session reading layer and shows its Chat with gt4llm's shared chat (sessionLayerProtocol). Two classes of Gt4Llm-Workbench are subclasses of gt4llm's chat (GtLWorkSessionChatRun, GtLWorkSessionLiveChatElement), so the package needs Gt4Llm-AgentSessions-UI to load; on a gt4llm whose chat lacks part of that protocol it loads, and the activation refuses with the first method missing."

	(Smalltalk globals includesKey: self sessionLayerClassName)
		ifFalse: [ ^ 'The Agent Workbench needs ' , self class requiredGtRelease
				, ': this image''s gt4llm has no Gt4Llm-AgentSessions.' ].
	^ self missingSessionLayerProtocol
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theMissing | 
			'The Agent Workbench needs ' , self class requiredGtRelease
				, ': this image''s gt4llm lacks ' , (', ' join: theMissing) , '.' ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> notActivatedReason [
	^ 'this image is an agent image: it manages no work sessions'
]

{ #category : 'printing' }
GtLWorkbenchActivation >> printOn: aStream [
	aStream
		nextPutAll: 'Activation of ';
		print: workbench
]

{ #category : 'running' }
GtLWorkbenchActivation >> resetForImageDirectory: aDirectory environmentVariables: aDictionaryOrNil [
	imageDirectory := aDirectory.
	environmentVariables := aDictionaryOrNil.
	vmSession := Smalltalk session.
	workbench resetAfterImageStart
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> runningOperations [
	"The operations disabling would leave half done: those of the work sessions and the one that holds the workbench target."

	| theOperations |
	theOperations := (workbench workSessions
			collect: [ :each | each submissions current ]
			thenReject: [ :each | each isNil ]) asOrderedCollection.
	workbench workbenchOperationInFlight
		ifNotNil: [ :anOperation | 
			(theOperations includes: anOperation)
				ifFalse: [ theOperations add: anOperation ] ].
	^ theOperations asArray
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> sessionLayerClassName [
	^ #GtLSessionEntryReader
]

{ #category : 'private' }
GtLWorkbenchActivation >> sessionLayerProtocol [
	"What the workbench uses of gt4llm's shared chat beyond its session reading layer, as class name -> selector pairs (a class-side selector after a class name ending with ' class'), the requirement of the README: missingSessionLayerReason names the first one this image's gt4llm lacks. GtLSessionChatElement>>#stopReachingTheEnd marks the chat that reaches its end on the rows' real heights, which the Chat's following needs; GtLSessionChatTurnState>>#isInterrupted lets the Chat mark a turn that only the run knows was interrupted (an ACP cancel); GtLSessionChatTurn>>#agentCaptionPartsWith:, #promptRole and #promptCaptionParts are the one rule of the captions, which the condensed chat follows too; GtLSessionPrompt>>#forgetAttachmentData keeps no pasted image in a chat that follows a file; GtLSessionChat>>#refreshSubagentSessions has the sub-agents' files read outside the chat's lock, and GtLSessionChatToolCall>>#taskLine and #taskLineOfSubagent: name a sub-agent as the call's Sub-agents view does."

	^ {#GtLSessionChatElement -> #showTheEnd.
		#GtLSessionChatElement -> #stopReachingTheEnd.
		#GtLSessionChatWorkElement -> #fitPartsOf:.
		#'GtLSessionChat class' -> #growingWith:.
		#GtLSessionChat -> #readUpTo:.
		#GtLSessionChat -> #refreshSubagentSessions.
		#GtLSessionChatToolCallExtra -> #isButton.
		#'GtLSessionChatToolCall class' -> #displayNameOf:.
		#GtLSessionChatToolCall -> #taskLine.
		#GtLSessionChatToolCall -> #taskLineOfSubagent:.
		#GtLSessionChatTurnState -> #isInterrupted.
		#GtLSessionChatTurn -> #agentCaptionPartsWith:.
		#GtLSessionChatTurn -> #promptRole.
		#GtLSessionChatTurn -> #promptCaptionParts.
		#GtLSessionPrompt -> #forgetAttachmentData}
]

{ #category : 'initialization' }
GtLWorkbenchActivation >> setWorkbench: aWorkbench imageDirectory: aDirectory [
	workbench := aWorkbench.
	imageDirectory := aDirectory.
	vmSession := Smalltalk session
]

{ #category : 'testing' }
GtLWorkbenchActivation >> shouldManageSessions [
	"An image the workbench image started carries the marker naming its descriptor, wherever its installation is (an existing installation in place); an image inside a work session folder without the marker (restarted by hand) is one too. An unreadable descriptor still means it is an agent image."

	^ [ (self markedDescriptor
		ifNil: [ GtLWorkSessionDescriptor forImageDirectory: imageDirectory ])
		ifNil: [ true ]
		ifNotNil: [ :aDescriptor | aDescriptor spec managesSessions ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'running' }
GtLWorkbenchActivation >> shutDown [
	"The lease is released also when Stop all failed: the next workbench image takes it at once."

	| theLeft |
	[ workbench monitor stop.
	theLeft := self applyQuitPolicy ] ensure: [ workbench lease release ].
	^ theLeft
]

{ #category : 'running' }
GtLWorkbenchActivation >> startUp [
	"Every entry point that activates a workbench reaches me: the image start (startUpNotingErrors), the scripts (activatedThrough:), the Start card, the workbench MCP tools and their service (activatedWorkbench). So the checks that gt4llm has the session reading layer, that the workbench's baseline is loaded and that the host can replace files atomically are here, before anything starts: without one of them the activation is refused with its reason."

	self shouldManageSessions ifFalse: [ ^ false ].
	(self missingSessionLayerReason
		ifNil: [ self missingBaselineReason ifNil: [ self unbuiltHostReason ] ])
		ifNotNil: [ :aReason | ^ GtLWorkbenchNotActivated signal: aReason ].
	workbench
		liftDeactivation;
		activate.
	^ true
]

{ #category : 'running' }
GtLWorkbenchActivation >> startUpNotingErrors [
	"Nothing may stop the image start: an error is noted in the monitor's errors, which the Workbench tool shows."

	^ [ self startUp ]
		on: Error
		do: [ :anError | 
			workbench monitor noteError: 'startup: ' , anError messageText asString.
			false ]
]

{ #category : 'testing' }
GtLWorkbenchActivation >> unbuiltHostReason [
	"Why the workbench cannot be activated on this host, or nil: the lease, the descriptors, the statuses and the settings are all replaced atomically, so a host that has not built that refuses the activation, and nothing half-works (GtLHost>>refusalFor:)."

	^ workbench system host refusalFor: #enableWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> workbench [
	^ workbench
]
