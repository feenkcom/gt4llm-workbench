"
I am the setting that decides whether the workbench is active in this image, off by default, so that GT can carry the workbench's code while the workbench does nothing: no Start card, no startup handler, no files, no processes. I am also the gate of the image's entry points (activatedWorkbench) and the utility that enables and disables the workbench. The image's enablement is made once by GtLWorkbenchActivation class>>#enablement and saved with the image; examples build their own on a memory workbench, with a session manager, homes and an announcer of their own.
"
Class {
	#name : 'GtLWorkbenchEnablement',
	#superclass : 'Object',
	#instVars : [
		'isEnabled',
		'activation',
		'sessionManager',
		'homes',
		'waitingSession',
		'defaultWorkbench',
		'announcer',
		'isDisabling'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchEnablement class >> activation: anActivation sessionManager: aSessionManager homes: aCollection [
	"For examples: the workbench of anActivation, aSessionManager, the GtHome elements of aCollection and an announcer of my own instead of the image's."

	^ self new
		setActivation: anActivation
		sessionManager: aSessionManager
		homes: aCollection
]

{ #category : 'instance creation' }
GtLWorkbenchEnablement class >> forThisImage [
	"The image's enablement is made once, by GtLWorkbenchActivation class>>#enablement: there an image of an earlier version is migrated, also when the code came without its class initialization (an Epicea apply)."

	^ self new
		migrateAnEarlierVersion;
		yourself
]

{ #category : 'session management' }
GtLWorkbenchEnablement >> activateAtImageStart [
	"GT's start does not rebuild the homes, and a home built while I was disabled has no card: I rebuild them."

	waitingSession := nil.
	self activation startUpNotingErrors
		ifTrue: [ self announcer
				announce: (GtLWorkbenchActivated workbench: activation workbench) ].
	self refreshHomes
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> activatedWorkbench [
	"The gate of the Start card, the manager tools and the manager service: nil while I do not offer the workbench, and in a session image."

	self offersTheWorkbench ifFalse: [ ^ nil ].
	self resetIfFromAnEarlierSession.
	^ self activation activatedWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> activation [
	"Made on first use, once enabled: making the default workbench reads its settings file."

	^ activation
		ifNil: [ activation := self newActivationOn: self defaultWorkbench ]
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> announcer [
	^ announcer ifNil: [ GtLWorkbenchActivation announcer ]
]

{ #category : 'testing' }
GtLWorkbenchEnablement >> decidesAbout: aWorkbench [
	^ aWorkbench notNil and: [ aWorkbench == self workbenchIfMade ]
]

{ #category : 'private' }
GtLWorkbenchEnablement >> defaultWorkbench [
	^ defaultWorkbench ifNil: [ GtLWorkbench default ]
]

{ #category : 'private - examples' }
GtLWorkbenchEnablement >> defaultWorkbench: aWorkbench [
	defaultWorkbench := aWorkbench
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> disable [
	"Answers at once when already disabled. Refused while operations run, which disabling would leave half done: disableStoppingOperations cancels them first. Answers what the quit policy left running: by default the work sessions keep running, and the next activation adopts them."

	self isDisabled ifTrue: [ ^ #() ].
	self refuseWhileDisabling.
	self runningOperations
		ifNotEmpty: [ :theOperations | ^ GtLWorkbenchDisableRefused signalFor: theOperations ].
	^ self disableCancellingOperations: false
]

{ #category : 'private' }
GtLWorkbenchEnablement >> disableCancellingOperations: aBoolean [
	self refuseWhileDisabling.
	isDisabling := true.
	^ [ isEnabled := false.
	waitingSession := nil.
	self sessionManager unregisterClassNamed: GtLWorkbenchActivation name.
	self existingActivation
		ifNil: [ #() ]
		ifNotNil: [ :anActivation | 
			anActivation
				deactivateBecause: self disabledReason
				cancellingOperations: aBoolean ] ]
		ensure: [ isDisabling := false.
			self refreshHomes ]
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> disableStoppingOperations [
	self isDisabled ifTrue: [ ^ #() ].
	^ self disableCancellingOperations: true
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> disabledReason [
	^ 'the workbench is disabled in this image: GtLWorkbenchActivation enable enables it'
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> enable [
	"Answers the activated workbench, or nil in a session image. Refused while a disabling runs. An error of the activation reaches the caller after the homes are refreshed; their card shows it too."

	self refuseWhileDisabling.
	isEnabled := true.
	waitingSession := nil.
	self register.
	^ [ self activatedWorkbench ] ensure: [ self refreshHomes ]
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> enableAtNextStart [
	"For a build script that saves the image: activating there would take the lease of the root before the save. Until the image starts again, the gate answers nil."

	self refuseWhileDisabling.
	isEnabled := true.
	waitingSession := Smalltalk session.
	self register
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> enableInBackgroundThen: anEndBlock [
	"As enable, in a process of the workbench's scheduler, since activating scans the work sessions and writes the manager agent's folder: the Coder toggle does not block the UI process. anEndBlock gets nil, or the error the enabling ended with, which the monitor's errors note too."

	| aWorkbench aBlock |
	aWorkbench := self activation workbench.
	aBlock := [ | aFailure |
		aFailure := [ self enable.
			nil ]
				on: Error
				do: [ :anError | 
					aWorkbench monitor noteError: 'enabling failed: ' , anError description.
					anError ].
		[ anEndBlock value: aFailure ]
			on: Error
			do: [ :anError | aWorkbench monitor noteError: 'after enabling: ' , anError description ] ].
	(aWorkbench environment scheduler
		newProcessFor: aBlock
		named: 'GtL enable the workbench'
		priority: aWorkbench settings backgroundPriority)
		ifNil: [ aBlock value ]
		ifNotNil: [ :aProcess | aProcess resume ]
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> existingActivation [
	"Makes nothing new. A default workbench that is active without an activation of mine was activated by an earlier version of this code, loaded in place: it is the image's workbench, and I adopt it."

	^ activation
		ifNil: [ self liveDefaultWorkbench
				ifNotNil: [ :aWorkbench | activation := self newActivationOn: aWorkbench ] ]
]

{ #category : 'views' }
GtLWorkbenchEnablement >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		priority: 1;
		question: 'Is the workbench enabled in this image, and what does that mean here: the startup handler, the workbench, the Start card?';
		items: [ self overviewRows ];
		column: 'Part'
			text: [ :each | each key ]
			width: 140;
		column: 'State' text: [ :each | each value ];
		actionUpdateButton
]

{ #category : 'views' }
GtLWorkbenchEnablement >> inactiveReason [
	self offersTheWorkbench ifFalse: [ ^ self notActivatedReason ].
	^ activation shouldManageSessions
		ifTrue: [ 'the Start card or a manager tool activates it' ]
		ifFalse: [ activation notActivatedReason ]
]

{ #category : 'initialization' }
GtLWorkbenchEnablement >> initialize [
	super initialize.
	isEnabled := false
]

{ #category : 'testing' }
GtLWorkbenchEnablement >> isDisabled [
	"The setting is off and nothing is left to deactivate."

	isEnabled ifTrue: [ ^ false ].
	^ self existingActivation
		ifNil: [ true ]
		ifNotNil: [ :anActivation | anActivation workbench isDeactivated ]
]

{ #category : 'testing' }
GtLWorkbenchEnablement >> isDisabling [
	^ isDisabling == true
]

{ #category : 'testing' }
GtLWorkbenchEnablement >> isEnabled [
	^ isEnabled
]

{ #category : 'private' }
GtLWorkbenchEnablement >> liveDefaultWorkbench [
	^ (defaultWorkbench ifNil: [ GtLWorkbench defaultIfMade ])
		ifNotNil: [ :aWorkbench | aWorkbench isActive ifTrue: [ aWorkbench ] ifFalse: [ nil ] ]
]

{ #category : 'migration' }
GtLWorkbenchEnablement >> migrateAnEarlierVersion [
	"An earlier version registered the startup handler at every load, so a registration alone does not make a manager: only an image whose default workbench is active stays enabled, and keeps that workbench. Elsewhere the registration goes."

	(self sessionManager hasRegistered: GtLWorkbenchActivation name)
		ifFalse: [ ^ self ].
	self existingActivation
		ifNil: [ ^ self sessionManager unregisterClassNamed: GtLWorkbenchActivation name ].
	isEnabled := true
]

{ #category : 'private' }
GtLWorkbenchEnablement >> newActivationOn: aWorkbench [
	^ GtLWorkbenchActivation
		workbench: aWorkbench
		imageDirectory: Smalltalk imageDirectory
]

{ #category : 'private' }
GtLWorkbenchEnablement >> newProcessFor: aBlock named: aName [
	"A process of the workbench's scheduler, or nil when there is no workbench to deactivate, or when the scheduler runs work in the caller (examples)."

	^ self existingActivation
		ifNotNil: [ :anActivation | 
			anActivation workbench environment scheduler
				newProcessFor: aBlock
				named: aName
				priority: anActivation workbench settings backgroundPriority ]
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> notActivatedReason [
	self isDisabling ifTrue: [ ^ GtLWorkbenchEnablementBusy new messageText ].
	isEnabled ifFalse: [ ^ self disabledReason ].
	self waitsForTheNextStart
		ifTrue: [ ^ 'the workbench is enabled from the next start of this image' ].
	^ self activation notActivatedReason
]

{ #category : 'testing' }
GtLWorkbenchEnablement >> offersTheWorkbench [
	"Whether the Start card, the manager tools and the manager service may activate the workbench now."

	^ isEnabled and: [ self waitsForTheNextStart not ]
]

{ #category : 'views' }
GtLWorkbenchEnablement >> overviewRows [
	^ {'Setting'
			-> ((isEnabled or: [ self isDisabling ])
					ifTrue: [ self stateText ]
					ifFalse: [ 'not enabled: GtLWorkbenchActivation enable enables it' ]).
		'Startup handler' -> self startupHandlerText.
		'Workbench' -> self workbenchStateText.
		'Start card'
			-> (self offersTheWorkbench
					ifTrue: [ 'offered to the Start section' ]
					ifFalse: [ 'not offered' ])}
]

{ #category : 'private - examples' }
GtLWorkbenchEnablement >> pretendANewSession [
	"As in the next VM session, before the startup handler ran: a wait for the next start is over."

	waitingSession ifNotNil: [ waitingSession := Object new ]
]

{ #category : 'printing' }
GtLWorkbenchEnablement >> printOn: aStream [
	aStream
		nextPutAll: 'Workbench ';
		nextPutAll: self stateText
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> refreshHomes [
	"GT's Start section asks its card methods again: in every open world, or in the homes an example gave me. Each update runs in the UI process of its home's space (BrElementUpdater)."

	homes ifNil: [ ^ GtWorld requestAllInstancesHomeUpdate ].
	homes do: [ :each | each requestWidgetUpdate ]
]

{ #category : 'private' }
GtLWorkbenchEnablement >> refuseWhileDisabling [
	"Enabling during a disabling would end with the setting on over a deactivated workbench, and a second disabling would apply the quit policy twice: both are refused rather than waited for, since enable runs in the UI process and a disabling may stop every work session."

	self isDisabling ifTrue: [ GtLWorkbenchEnablementBusy signal ]
]

{ #category : 'private' }
GtLWorkbenchEnablement >> register [
	self sessionManager registerUserClassNamed: GtLWorkbenchActivation name
]

{ #category : 'session management' }
GtLWorkbenchEnablement >> resetAfterImageStart [
	"A snapshot keeps the objects of the image that saved it: a copy of a manager image starts with its cached directory and environment, its monitor process and its held lease. Every start asks again."

	self activation
		resetForImageDirectory: Smalltalk imageDirectory
		environmentVariables: nil
]

{ #category : 'session management' }
GtLWorkbenchEnablement >> resetIfFromAnEarlierSession [
	"An activation saved while I was disabled, when the startup handler did not run, would still judge with the directory and environment of the VM session that made it."

	activation
		ifNotNil: [ :anActivation | anActivation isFromAnEarlierSession ifTrue: [ self resetAfterImageStart ] ]
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> runningOperations [
	^ self existingActivation
		ifNil: [ #() ]
		ifNotNil: [ :anActivation | anActivation runningOperations ]
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> sessionManager [
	^ sessionManager ifNil: [ SessionManager default ]
]

{ #category : 'initialization' }
GtLWorkbenchEnablement >> setActivation: anActivation sessionManager: aSessionManager homes: aCollection [
	activation := anActivation.
	sessionManager := aSessionManager.
	homes := aCollection.
	announcer := Announcer new
]

{ #category : 'views' }
GtLWorkbenchEnablement >> startupHandlerText [
	(self sessionManager hasRegistered: GtLWorkbenchActivation name)
		ifFalse: [ ^ 'not registered' ].
	^ isEnabled
		ifTrue: [ 'registered' ]
		ifFalse: [ 'registered by an earlier version; it does nothing while the workbench is not enabled' ]
]

{ #category : 'views' }
GtLWorkbenchEnablement >> stateText [
	self isDisabling ifTrue: [ ^ 'being disabled' ].
	isEnabled ifFalse: [ ^ 'not enabled' ].
	^ self waitsForTheNextStart
		ifTrue: [ 'enabled from the next start of this image' ]
		ifFalse: [ 'enabled' ]
]

{ #category : 'testing' }
GtLWorkbenchEnablement >> waitsForTheNextStart [
	^ waitingSession notNil and: [ waitingSession == Smalltalk session ]
]

{ #category : 'private' }
GtLWorkbenchEnablement >> workbenchIfMade [
	^ activation
		ifNil: [ defaultWorkbench ifNil: [ GtLWorkbench defaultIfMade ] ]
		ifNotNil: [ :anActivation | anActivation workbench ]
]

{ #category : 'views' }
GtLWorkbenchEnablement >> workbenchStateText [
	| aWorkbench aRoot |
	self existingActivation ifNil: [ ^ 'not made: nothing was activated' ].
	aWorkbench := activation workbench.
	aRoot := aWorkbench layout root fullName.
	aWorkbench monitor isRunning ifTrue: [ ^ 'active at ' , aRoot ].
	^ 'not active, at ' , aRoot , ': ' , self inactiveReason
]
