"
I build the steps of Stop image, Stop without saving, Kill image and Shut down for a work session. Stop image either saves the image through its verified control channel and quits, or quits without saving and keeps the work session's own work since its latest start for its next start (GtLUnsavedWork); which one is decided from the facts the plan shows. Stop without saving always quits the second way. Kill never saves and says what it loses.
"
Class {
	#name : 'GtLImageStopStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'steps' }
GtLImageStopStepBuilder >> addKillImageStepsTo: anOperation [
	"A kill keeps the own work Epicea had written, as a quit without saving does; only what Epicea had not written yet is lost."

	| anUnsavedWork aKill |
	anUnsavedWork := GtLUnsavedWork workSession: workSession.
	aKill := anOperation
			addStep: 'Kill image'
			do: [ :aStep | self imageController kill: aStep ].
	anUnsavedWork isReadable
		ifTrue: [ aKill
				beCommitPoint: 'sends KILL to the image process tree, only to a confirmed identity (pid and start time); the image is never saved: its own work that Epicea wrote (' , self imageController unsavedChangesText
						, ') is kept for its next start by the last step; only changes Epicea had not written yet are lost' ]
		ifFalse: [ aKill
				beCommitPoint: 'sends KILL to the image process tree, only to a confirmed identity (pid and start time); the image is never saved: its unsaved work is lost (' , self imageController unsavedChangesText , ')';
				beLosingWork ].
	self addWaitForImageExitStepTo: anOperation.
	anUnsavedWork addStepsTo: anOperation
]

{ #category : 'steps' }
GtLImageStopStepBuilder >> addQuitKeepingTheWorkStepsTo: anOperation labelled: aString [
	"A quit without saving keeps the session's own work since its latest start in a file its next start replays; only work that cannot be read now is lost."

	| anUnsavedWork aQuit |
	anUnsavedWork := GtLUnsavedWork workSession: workSession.
	aQuit := anOperation
			addStep: aString
			do: [ :aStep | self imageController quit: aStep ].
	anUnsavedWork isReadable
		ifTrue: [ aQuit
				beCommitPoint: 'the image quits without saving (through the control channel, else TERM to its process tree): what changed in it since its latest save is lost, except its own code changes: its unsaved work ('
						, self imageController unsavedChangesText
						, ') is kept for its next start by the last step' ]
		ifFalse: [ aQuit
				beCommitPoint: 'the image quits without saving (through the control channel, else TERM to its process tree): its unsaved work is lost ('
						, self imageController unsavedChangesText
						, '), and all else that changed in it since its latest save';
				beLosingWork ].
	self addWaitForImageExitStepTo: anOperation.
	anUnsavedWork addStepsTo: anOperation
]

{ #category : 'steps' }
GtLImageStopStepBuilder >> addSaveAndQuitStepTo: anOperation [
	(anOperation
		addStep: 'Save and quit image'
		do: [ :aStep | self imageController saveAndQuit: aStep ])
		beCommitPoint: 'the image saves itself through the control channel and quits; its own work is in the image at its next start'
]

{ #category : 'steps' }
GtLImageStopStepBuilder >> addShutdownStepsTo: anOperation [
	(GtLAgentStopStepBuilder workSession: workSession) addStopAgentIfAliveStepTo: anOperation.
	(anOperation
		addStep: 'Find the image process'
		do: [ :aStep | self imageController findLiveImage: aStep ])
		intent: 'finds the image process by its pid and start time'.
	self addStopImageStepsTo: anOperation
]

{ #category : 'steps' }
GtLImageStopStepBuilder >> addStopImageStepsTo: anOperation [
	"Whether the image saves is decided here, from the facts the plan shows: it saves when it can, and the step does not do less than its plan says. Both ways keep the session's own work."

	workSession spec managerHooks
		do: [ :each | each addBeforeStopStepsTo: anOperation for: workSession ].
	self stopsBySaving
		ifTrue: [ self addSaveAndQuitStepTo: anOperation.
			self addWaitForImageExitStepTo: anOperation ]
		ifFalse: [ self
				addQuitKeepingTheWorkStepsTo: anOperation
				labelled: self quitLabel ]
]

{ #category : 'steps' }
GtLImageStopStepBuilder >> addStopWithoutSavingStepsTo: anOperation [
	workSession spec managerHooks
		do: [ :each | each addBeforeStopStepsTo: anOperation for: workSession ].
	self
		addQuitKeepingTheWorkStepsTo: anOperation
		labelled: self quitWithoutSavingLabel
]

{ #category : 'steps' }
GtLImageStopStepBuilder >> addWaitForImageExitStepTo: anOperation [
	(anOperation
		addStep: 'Wait until the image process ended'
		do: [ :aStep | self imageController waitForExit: aStep ])
		intent: 'waits until the image process is gone'
]

{ #category : 'accessing' }
GtLImageStopStepBuilder >> imageSaveRefusal [
	"Why the image cannot save itself at Stop, or nil. Only a ready image saves, through its verified control channel: a starting or failed image would keep its half-done start, and an image that does not respond would not start its save. A crashed image may still have a channel flagged verified, so the liveness comes first."

	workSession facts imageAlive = false
		ifTrue: [ ^ 'the image process is not running' ].
	workSession facts isNotResponding ifTrue: [ ^ 'the image does not respond' ].
	(self imageController controlChannel notNil
		and: [ self imageController controlChannel isVerified ])
		ifFalse: [ ^ 'no verified control channel' ].
	workSession facts imageState = #failed ifTrue: [ ^ 'its startup failed' ].
	workSession facts imageState = #ready
		ifFalse: [ ^ 'it has not reported ready' ].
	^ nil
]

{ #category : 'accessing' }
GtLImageStopStepBuilder >> label [
	^ 'Image stop'
]

{ #category : 'accessing' }
GtLImageStopStepBuilder >> quitLabel [
	"Stop image quits without saving only when the image cannot save."

	workSession facts imageAlive = false ifTrue: [ ^ self quitWithoutSavingLabel ].
	^ 'Quit image (cannot save: ' , self imageSaveRefusal , ')'
]

{ #category : 'accessing' }
GtLImageStopStepBuilder >> quitWithoutSavingLabel [
	workSession facts imageAlive = false
		ifTrue: [ ^ 'Quit image (not running: nothing to quit)' ].
	^ 'Quit image'
]

{ #category : 'testing' }
GtLImageStopStepBuilder >> stopsBySaving [
	^ self imageSaveRefusal isNil
]
