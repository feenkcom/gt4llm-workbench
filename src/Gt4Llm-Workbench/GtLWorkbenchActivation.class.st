"
I start and stop the image's workbench with the image, once the workbench is enabled in it (GtLWorkbenchEnablement; off until GtLWorkbenchActivation enable). My class side is then a SessionManager handler: at image start I activate the workbench (descriptor scan, monitor) and the enablement announces it and rebuilds the homes; at quit I apply the quit policy, so running work sessions stay running unless the settings say to stop them. In a session or worker image I activate nothing unless its spec says it manages work sessions. My class side is also the entry point of scripts (workbench, activate:) and of enabling and disabling the workbench, also in a folder of the user's choice (enableIn:, root).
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
	"A workbench a script made on another root (GtLWorkbench root:environment:) gets the lease, a scan and the monitor, without which nothing probes its work sessions; the image's own workbench goes through its enablement. Answers aWorkbench, or signals GtLWorkbenchNotActivated with the reason, also when another live manager holds that root."

	^ self activatedThrough: (self entryGateOf: aWorkbench)
]

{ #category : 'private' }
GtLWorkbenchActivation class >> activatedThrough: aGate [
	"Another live manager may hold the root's lease: then the workbench answered is not active, and a script would meet read-only refusals one by one."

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
	"Ends what activate: started on another root: the manager service stops, the quit policy runs (the work sessions keep running unless the workbench's settings say to stop them), the monitor stops and the lease is released; activate: lifts it again. Answers what a Stop all of the quit policy left behind, nothing when the policy leaves the work sessions running. The image's own workbench is disabled instead (disable)."

	(self enablement decidesAbout: aWorkbench)
		ifTrue: [ ^ self
				error: 'the image''s own workbench is not deactivated by a script: GtLWorkbenchActivation disable disables it' ].
	^ (self enablement newActivationOn: aWorkbench)
		deactivateBecause: 'deactivated by a script: GtLWorkbenchActivation activate: activates it again'
		cancellingOperations: false
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> disable [
	"Stops the manager service and the monitor, applies the quit policy (the work sessions keep running unless the settings say to stop them), releases the root, unregisters the startup handler and hides the Start card in every open world. Refused while operations run, or while a disabling runs; answers at once when already disabled. Answers what is left running."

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
	"Registers the startup handler, activates the image's workbench and shows the Start card in every open world. Refused while a disabling runs. Answers the activated workbench, or nil in a session image."

	^ self enablement enable
]

{ #category : 'enabling' }
GtLWorkbenchActivation class >> enableAtNextStart [
	^ self enablement enableAtNextStart
]

{ #category : 'gt-extensions' }
GtLWorkbenchActivation class >> enableFromToggle: aToggle [
	"Never in the UI process: activating scans the work sessions and writes the manager agent's folder."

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
	"Enables the workbench on the folder aDirectoryOrPath (a path or a folder reference), made when missing; the choice is saved with the image. Enabled on another folder, this switches: the workbench is disabled there and enabled on the new one, whose work sessions are read as usual; the old folder stays as it was. Refused with the reason (GtLWorkbenchRootRefused), with nothing changed, while work sessions of the current folder live or operations run, while GTL_WORKBENCH_ROOT names the folder, or while another live manager holds the new one."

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
		ifNil: [ enablement ifNil: [ enablement := GtLWorkbenchEnablement forThisImage ] ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation class >> entryGateOf: aWorkbench [
	"What decides whether aWorkbench may be activated, answering activatedWorkbench and notActivatedReason: the image's enablement for its own workbench, an activation of its own for a workbench on another root."

	(self enablement decidesAbout: aWorkbench) ifTrue: [ ^ self enablement ].
	^ self enablement newActivationOn: aWorkbench
]

{ #category : 'deprecated' }
GtLWorkbenchActivation class >> gateOf: aWorkbench [
	^ self entryGateOf: aWorkbench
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

{ #category : 'private - examples' }
GtLWorkbenchActivation class >> useEnablement: anEnablement during: aBlock [
	"The entry points that GT and the session manager call on me follow anEnablement in this process while aBlock runs: for examples, which must not enable the image's workbench."

	^ GtLWorkbenchEnablementVariable value: anEnablement during: aBlock
]

{ #category : 'scripting' }
GtLWorkbenchActivation class >> workbench [
	"The entry point of scripts: the image's workbench, activated as the Start card activates it (the lease, a scan, the monitor), or GtLWorkbenchNotActivated with the reason while it is not enabled, enabled only from the next start, being disabled, in a session image, or while another live manager holds its root."

	^ self activatedThrough: self enablement
]

{ #category : 'instance creation' }
GtLWorkbenchActivation class >> workbench: aWorkbench imageDirectory: aDirectory [
	^ self new setWorkbench: aWorkbench imageDirectory: aDirectory
]

{ #category : 'actions' }
GtLWorkbenchActivation >> activatedWorkbench [
	"The one gate of the entry points that activate a workbench: the image startup, the home card, the manager tools and the manager service. A session image, or a copy of one, activates nothing and answers nil."

	^ self startUp ifTrue: [ workbench ] ifFalse: [ nil ]
]

{ #category : 'running' }
GtLWorkbenchActivation >> applyQuitPolicy [
	"Answers what is left after Stop all; nothing when the policy leaves the work sessions running. The one-shot override is used up."

	| aSettings |
	aSettings := workbench settings.
	aSettings shouldStopSessionsAtQuit ifFalse: [ ^ #() ].
	aSettings stopAllAtNextQuit: false.
	workbench saveSettings.
	^ workbench stopAllBlocking
]

{ #category : 'running' }
GtLWorkbenchActivation >> cancelRunningOperations [
	"As Stop all does, and bounded by its timeout: an operation that has not ended by then is refused at its next step by the deactivated workbench."

	| theOperations |
	theOperations := self runningOperations.
	theOperations do: [ :each | each cancel ].
	workbench environment waiter
		waitUntil: [ theOperations allSatisfy: [ :each | each isEnded ] ]
		timeout: workbench settings stopAllTimeout
]

{ #category : 'running' }
GtLWorkbenchActivation >> deactivateBecause: aReason cancellingOperations: aBoolean [
	"What quitting does (shutDown), after the manager service stops; its port stays in the settings, so the next activation serves it again. From the start only the quit policy's shutdowns are admitted; at the end the workbench refuses to act until it is activated again, also when a step failed. Answers what the quit policy left running."

	^ [ workbench beginDeactivation.
	aBoolean ifTrue: [ self cancelRunningOperations ].
	workbench stopManagerServiceKeepingItsPort.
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

{ #category : 'accessing' }
GtLWorkbenchActivation >> imageDirectory [
	^ imageDirectory
]

{ #category : 'testing' }
GtLWorkbenchActivation >> isFromAnEarlierSession [
	"An activation made by an earlier version recorded no VM session: it is taken as one of this session."

	^ (vmSession ifNil: [ vmSession := Smalltalk session ]) ~~ Smalltalk session
]

{ #category : 'testing' }
GtLWorkbenchActivation >> markedDescriptor [
	"The descriptor the manager named in the environment when it started this image, or nil."

	^ (self environmentVariables
		at: GtLWorkSessionDescriptor markerVariable
		ifAbsent: [ nil ])
		ifNotNil: [ :aPath | 
			GtLWorkSessionDescriptor
				readFromDirectory: (imageDirectory fileSystem referenceTo: aPath) parent ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> notActivatedReason [
	^ 'this image is a session image: it manages no work sessions'
]

{ #category : 'private - examples' }
GtLWorkbenchActivation >> pretendMadeInAnEarlierSession [
	vmSession := Object new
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
	^ workbench workSessions
		collect: [ :each | each queue current ]
		thenReject: [ :each | each isNil ]
]

{ #category : 'initialization' }
GtLWorkbenchActivation >> setWorkbench: aWorkbench imageDirectory: aDirectory [
	workbench := aWorkbench.
	imageDirectory := aDirectory.
	vmSession := Smalltalk session
]

{ #category : 'testing' }
GtLWorkbenchActivation >> shouldManageSessions [
	"An image the manager started carries the marker naming its descriptor, wherever its installation is (an existing installation in place); an image inside a work session folder without the marker (restarted by hand) is one too. An unreadable descriptor still means it is a session image."

	^ [ (self markedDescriptor
		ifNil: [ GtLWorkSessionDescriptor forImageDirectory: imageDirectory ])
		ifNil: [ true ]
		ifNotNil: [ :aDescriptor | aDescriptor spec managesSessions ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'running' }
GtLWorkbenchActivation >> shutDown [
	| theLeft |
	workbench monitor stop.
	theLeft := self applyQuitPolicy.
	workbench lease release.
	^ theLeft
]

{ #category : 'running' }
GtLWorkbenchActivation >> startUp [
	self shouldManageSessions ifFalse: [ ^ false ].
	workbench
		liftDeactivation;
		activate.
	^ true
]

{ #category : 'running' }
GtLWorkbenchActivation >> startUpNotingErrors [
	"Nothing may stop the image start: an error is noted in the monitor's errors, which the workbench tool shows."

	^ [ self startUp ]
		on: Error
		do: [ :anError | 
			workbench monitor noteError: 'startup: ' , anError messageText asString.
			false ]
]

{ #category : 'accessing' }
GtLWorkbenchActivation >> workbench [
	^ workbench
]
