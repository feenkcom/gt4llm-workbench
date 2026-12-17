"
I am the setting that decides whether the workbench is active in this image, off by default, so that GT can carry the workbench's code while the workbench does nothing: no Start card, no startup handler, no files, no processes. I am also the gate of the image's entry points (activatedWorkbench), the utility that enables and disables the workbench, and the keeper of the folder chosen for it (chosenRoot, enableIn:; GtLWorkbenchRootChoice decides the folder). The image's enablement is made once by GtLWorkbenchActivation class>>#enablement and saved with the image; examples build their own on a memory workbench, with a session manager, homes and an announcer of their own.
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
		'isDisabling',
		'chosenRoot',
		'environmentVariables',
		'codeLayout'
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

{ #category : 'accessing' }
GtLWorkbenchEnablement >> chosenRoot [
	"The folder chosen in this image (enableIn:), saved with it; nil for the default of the code."

	^ chosenRoot
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> codeLayout [
	^ codeLayout ifNil: [ GtLWorkbenchLayout current ]
]

{ #category : 'private - examples' }
GtLWorkbenchEnablement >> codeLayout: aLayout [
	codeLayout := aLayout
]

{ #category : 'private' }
GtLWorkbenchEnablement >> deactivateReplaced: aWorkbench [
	"Once a switch succeeded: aWorkbench, no longer the image's, says where the image's workbench went. Its lease is withdrawn before its tools are told (GtLWorkbenchDeactivated), so a tool that fails on that announcement does not undo the switch."

	[ aWorkbench deactivateBecause: (self movedReasonFrom: aWorkbench) ]
		on: Error
		do: [ :anError | anError return: nil ]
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
	defaultWorkbench := aWorkbench.
	codeLayout ifNil: [ codeLayout := aWorkbench layout ]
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
	"Answers the activated workbench, or nil in a session image. Refused while a disabling runs. A disabled workbench follows the folder decided now (GtLWorkbenchRootChoice) first. An error of the activation reaches the caller after the homes are refreshed; their card shows it too."

	self refuseWhileDisabling.
	self isDisabled ifTrue: [ self followTheRootChoice ].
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
GtLWorkbenchEnablement >> enableIn: aDirectoryOrPath [
	"Enables the image's workbench on the folder aDirectoryOrPath (a path string or a folder reference), made when missing, which becomes this image's choice, saved with it. An existing workbench there is read as usual. Enabled on another folder, this is a switch: the workbench is disabled there and enabled on the new folder; the old folder keeps its work sessions and their files and can be chosen again. Refused with the reason (GtLWorkbenchRootRefused), with nothing changed, for a folder that may not be a root, while GTL_WORKBENCH_ROOT decides the folder, while work sessions of the current folder live or operations run, and while another live manager holds the new folder. A switch that fails once the workbench is disabled (the enabling fails, or another manager took the new folder's lease meanwhile) puts the old choice and the old workbench back, enabled again when it was, with the reason it had otherwise, and is refused with the reason. Only a switch that succeeded deactivates the old workbench with a reason that says where the image's workbench went. Answers as enable."

	| aChoice aRoot aWorkbench anOld wasEnabled aFailure |
	self refuseWhileDisabling.
	aChoice := self rootChoice.
	aRoot := aChoice directoryOf: aDirectoryOrPath.
	aRoot = aChoice root ifTrue: [ ^ self enable ].
	(self refusalToMoveTo: aRoot)
		ifNotNil: [ :aReason | ^ GtLWorkbenchRootRefused signal: aReason ].
	aWorkbench := GtLWorkbench
			layout: (aChoice codeLayout withRoot: aRoot)
			environment: self environmentForANewRoot.
	aWorkbench lease allowsWriting
		ifFalse: [ ^ GtLWorkbenchRootRefused signal: aWorkbench lease readOnlyReason ].
	aRoot ensureCreateDirectory.
	anOld := self workbenchIfMade.
	wasEnabled := self isEnabled.
	self disable.
	aFailure := self
			failureOfSwitchingTo: aWorkbench
			choosing: (aRoot = aChoice defaultRoot ifTrue: [ nil ] ifFalse: [ aRoot ]).
	aFailure
		ifNil: [ anOld ifNotNil: [ self deactivateReplaced: anOld ].
			^ self activation workbench ].
	self
		switchBackFrom: aWorkbench
		to: anOld
		choice: aChoice chosenRoot
		enabled: wasEnabled.
	^ GtLWorkbenchRootRefused
		signal: 'the workbench folder stays ' , aChoice root fullName , ': enabling on '
				, aRoot fullName , ' failed: ' , aFailure
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> enableIn: aDirectoryOrPath inBackgroundThen: anEndBlock [
	"As enableIn:, in the background as enableInBackgroundThen:. anEndBlock gets nil, the refusal (GtLWorkbenchRootRefused), or the error the enabling ended with."

	self
		inBackground: [ self enableIn: aDirectoryOrPath ]
		named: 'GtL enable the workbench in a folder'
		then: anEndBlock
]

{ #category : 'actions' }
GtLWorkbenchEnablement >> enableInBackgroundThen: anEndBlock [
	"As enable, in a process of the workbench's scheduler, since activating scans the work sessions and writes the manager agent's folder: the Coder toggle does not block the UI process. anEndBlock gets nil, or the error the enabling ended with, which the monitor's errors note too."

	self
		inBackground: [ self enable ]
		named: 'GtL enable the workbench'
		then: anEndBlock
]

{ #category : 'private' }
GtLWorkbenchEnablement >> environmentForANewRoot [
	"The seams of the workbench made so far: an example's fakes stay in place."

	^ self workbenchIfMade
		ifNil: [ GtLWorkbenchEnvironment new ]
		ifNotNil: [ :aWorkbench | aWorkbench environment ]
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> environmentVariables [
	"The one holder of the environment variables of the image's workbench: nil in the image, which reads those of this VM session; an example's own dictionary otherwise. Every activation gets them from here (newActivationOn:)."

	^ environmentVariables ifNil: [ Smalltalk os environment asDictionary ]
]

{ #category : 'private - examples' }
GtLWorkbenchEnablement >> environmentVariables: aDictionary [
	environmentVariables := aDictionary.
	activation
		ifNotNil: [ :anActivation | anActivation environmentVariables: aDictionary ]
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> existingActivation [
	"Makes nothing new. A default workbench that is active without an activation of mine was activated by an earlier version of this code, loaded in place: it is the image's workbench, and I adopt it."

	^ activation
		ifNil: [ self liveDefaultWorkbench
				ifNotNil: [ :aWorkbench | activation := self newActivationOn: aWorkbench ] ]
]

{ #category : 'private' }
GtLWorkbenchEnablement >> failureOfSwitchingTo: aWorkbench choosing: aChosenRootOrNil [
	"The one protected step of a switch, after the disabling: aChosenRootOrNil becomes the image's choice, aWorkbench the image's workbench, and it is enabled. nil once it is enabled and may write on its folder; else why not: a step failed, or another live manager took the folder's lease after the switch checked it."

	^ [ chosenRoot := aChosenRootOrNil.
	self replaceWorkbenchBy: aWorkbench.
	self enable
		ifNotNil: [ :anActive | anActive mayWrite ifTrue: [ nil ] ifFalse: [ anActive notActivatedReason ] ] ]
		on: Error
		do: [ :anError | anError return: anError messageText asString ]
]

{ #category : 'views' }
GtLWorkbenchEnablement >> folderText [
	| aChoice |
	aChoice := self rootChoice.
	^ aChoice root fullName , ' (' , aChoice originText , ')'
]

{ #category : 'private' }
GtLWorkbenchEnablement >> followTheRootChoice [
	"At image start and at enable: GTL_WORKBENCH_ROOT may name another folder than the one the saved workbench is on, and a start without it goes back to the chosen one."

	| aLayout |
	aLayout := self workbenchLayout.
	self workbenchIfMade
		ifNotNil: [ :aWorkbench | 
			aWorkbench layout root = aLayout root
				ifFalse: [ self
						useWorkbench: (GtLWorkbench layout: aLayout environment: aWorkbench environment) ] ]
]

{ #category : 'private' }
GtLWorkbenchEnablement >> forgetTheWorkbench [
	"As before any workbench was made: the next use makes it on the folder decided then."

	activation := nil.
	defaultWorkbench := nil.
	GtLWorkbench useAsDefault: nil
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

{ #category : 'private' }
GtLWorkbenchEnablement >> inBackground: anEnableBlock named: aName then: anEndBlock [
	"A refusal of a folder is answered, not noted: nothing changed. The scheduler is that of the workbench made so far."

	| aWorkbench aBlock |
	aWorkbench := self activation workbench.
	aBlock := [ | aFailure |
		aFailure := [ [ anEnableBlock value.
			nil ] on: GtLWorkbenchRootRefused do: [ :aRefusal | aRefusal ] ]
				on: Error
				do: [ :anError | 
					aWorkbench monitor noteError: 'enabling failed: ' , anError description.
					anError ].
		[ anEndBlock value: aFailure ]
			on: Error
			do: [ :anError | aWorkbench monitor noteError: 'after enabling: ' , anError description ] ].
	(aWorkbench environment scheduler
		newProcessFor: aBlock
		named: aName
		priority: aWorkbench settings backgroundPriority)
		ifNil: [ aBlock value ]
		ifNotNil: [ :aProcess | aProcess resume ]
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
GtLWorkbenchEnablement >> movedReasonFrom: aWorkbench [
	"Why aWorkbench, no longer the image's workbench, is deactivated: where the image's workbench went, and how to come back."

	| aChoice |
	aChoice := self rootChoice.
	^ 'the image''s workbench moved to ' , aChoice root fullName , ' ('
		, aChoice originText , '): '
		, (aChoice environmentRoot
				ifNil: [ 'GtLWorkbenchActivation enableIn: ''' , aWorkbench layout root fullName
						, ''' switches back' ]
				ifNotNil: [ 'start the image without '
						, GtLWorkbenchRootChoice environmentVariableName
						, ' to choose this folder again' ])
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> newActivationOn: aWorkbench [
	"An activation of aWorkbench in this image, with my environment variables: also one for a workbench on another root (GtLWorkbenchActivation class>>#entryGateOf:)."

	^ (GtLWorkbenchActivation
		workbench: aWorkbench
		imageDirectory: Smalltalk imageDirectory)
		environmentVariables: self environmentVariables;
		yourself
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
		'Folder' -> self folderText.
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
GtLWorkbenchEnablement >> refusalToMoveTo: aRoot [
	"Why the image's workbench may not move to aRoot now, or nil. A live work session keeps the paths of its folder, and an operation would be left half done."

	self rootChoice environmentRoot
		ifNotNil: [ :aDirectory | 
			^ GtLWorkbenchRootChoice environmentVariableName
				, ' names the workbench folder at this image start (' , aDirectory fullName
				, '): start the image without it to choose another folder' ].
	self runningOperations
		ifNotEmpty: [ :theOperations | 
			^ 'operations run ('
				, (', ' join: (theOperations collect: [ :each | each label ]))
				, '): wait for them, or cancel them, before choosing another folder' ].
	^ self workbenchIfMade
		ifNotNil: [ :aWorkbench | 
			(GtLStopAll workbench: aWorkbench) liveWorkSessions
				ifEmpty: [ nil ]
				ifNotEmpty: [ :theWorkSessions | 
					'work sessions of ' , aWorkbench layout root fullName , ' still run ('
						, (', ' join: (theWorkSessions collect: [ :each | each name ]))
						, '): shut them down before choosing another folder' ] ]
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

{ #category : 'private' }
GtLWorkbenchEnablement >> replaceWorkbenchBy: aWorkbench [
	"The image's workbench is now aWorkbench, on another root. Answers the one it replaces, its manager service stopped and its folder not touched, or nil when none was made yet: then aWorkbench is the one made."

	| anOld |
	anOld := self workbenchIfMade.
	(anOld isNil or: [ GtLWorkbench defaultIfMade == anOld ])
		ifTrue: [ GtLWorkbench useAsDefault: aWorkbench ].
	anOld ifNil: [ ^ nil ].
	defaultWorkbench ifNotNil: [ defaultWorkbench := aWorkbench ].
	activation ifNotNil: [ activation := activation forWorkbench: aWorkbench ].
	anOld stopManagerServiceKeepingItsPort.
	^ anOld
]

{ #category : 'session management' }
GtLWorkbenchEnablement >> resetAfterImageStart [
	"A snapshot keeps the objects of the image that saved it: a copy of a manager image starts with its cached directory and environment variables, what its workbench read of the saving machine, its monitor process and its held lease, on the folder decided then. Every start asks again: the activation is reset first (the variables of this VM session, the saved monitor stops, the lease is a new one, the machine is read again), then the image's workbench follows the folder decided at this start, and a workbench it replaces is deactivated."

	self activation
		resetForImageDirectory: Smalltalk imageDirectory
		environmentVariables: self environmentVariables.
	self followTheRootChoice
]

{ #category : 'session management' }
GtLWorkbenchEnablement >> resetIfFromAnEarlierSession [
	"An activation saved while I was disabled, when the startup handler did not run, would still judge with the directory and environment of the VM session that made it."

	activation
		ifNotNil: [ :anActivation | anActivation isFromAnEarlierSession ifTrue: [ self resetAfterImageStart ] ]
]

{ #category : 'accessing' }
GtLWorkbenchEnablement >> rootChoice [
	^ GtLWorkbenchRootChoice
		chosenRoot: chosenRoot
		environmentVariables: self environmentVariables
		codeLayout: self codeLayout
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
	"An example's enablement sees no variable of the real environment: it shares the dictionary of its activation. The folder of its workbench is its default."

	activation := anActivation.
	sessionManager := aSessionManager.
	homes := aCollection.
	announcer := Announcer new.
	environmentVariables := anActivation
			ifNil: [ Dictionary new ]
			ifNotNil: [ anActivation environmentVariables ].
	anActivation ifNotNil: [ codeLayout := anActivation workbench layout ]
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

{ #category : 'private' }
GtLWorkbenchEnablement >> switchBackFrom: aDroppedWorkbench to: aWorkbenchOrNil choice: aChosenRootOrNil enabled: aBoolean [
	"A switch that failed after the disabling: the image's choice and workbench are as before it, enabled again when they were; a workbench that was disabled keeps the reason it had. aDroppedWorkbench, made for the new folder, is stopped (its manager service, monitor and lease). With no workbench made before the switch, none is the image's again."

	[ self disable ] on: Error do: [ :anError | anError return: nil ].
	[ aDroppedWorkbench stopManagerServiceKeepingItsPort.
	aDroppedWorkbench isDeactivated
		ifFalse: [ aDroppedWorkbench deactivateBecause: self disabledReason ] ]
		on: Error
		do: [ :anError | anError return: nil ].
	chosenRoot := aChosenRootOrNil.
	aWorkbenchOrNil
		ifNil: [ self forgetTheWorkbench ]
		ifNotNil: [ self replaceWorkbenchBy: aWorkbenchOrNil ].
	aBoolean ifTrue: [ self enable ]
]

{ #category : 'private' }
GtLWorkbenchEnablement >> useWorkbench: aWorkbench [
	"The image's workbench is now aWorkbench, on another root (replaceWorkbenchBy:). The one it replaces is deactivated (its monitor, lease renewal and manager service stop) with a reason that says where the image's workbench went."

	(self replaceWorkbenchBy: aWorkbench)
		ifNotNil: [ :anOld | anOld deactivateBecause: (self movedReasonFrom: anOld) ]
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

{ #category : 'accessing' }
GtLWorkbenchEnablement >> workbenchLayout [
	"The layout the image's workbench is made on (GtLWorkbench class>>#default)."

	^ self rootChoice layout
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
