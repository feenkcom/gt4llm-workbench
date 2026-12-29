"
I am the planner of the kinds that end a work session's agent image: Stop image, Stop without saving, Kill image, and the image part of Shut down.

I plan from the facts of the work session ({{gtClass:GtLWorkSessionFactSource}}): the image process the plan is for, by pid and start time (imageIdentity), whether it is alive, why it cannot save (saveRefusal) and whether its unsaved work can be read (unsavedWorkReadable). A plan shown before one of them changed is stale, and the stop actions act only on that process; the image part of Shut down names none and finds the process when its step runs ({{gtClass:GtLShutdownImagePlanner}}).

What my subclasses share: a quit without saving or a kill is the commit point, followed by a wait for the process to exit and a last step that keeps the session's own work since its latest start for its next start ({{gtClass:GtLKeepUnsavedWorkAction}}). When that work cannot be read, the quit or the kill is marked as losing it, so its plan needs a confirmation.
"
Class {
	#name : 'GtLEndImagePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLEndImagePlanner class >> isAbstract [
	^ self == GtLEndImagePlanner
]

{ #category : 'planning' }
GtLEndImagePlanner >> addKeepUnsavedWorkTo: aPlan from: aFacts [
	^ self
		add: (GtLUnsavedWork workSession: aFacts target workSession) keepAction
		to: aPlan
		from: aFacts
]

{ #category : 'planning' }
GtLEndImagePlanner >> addQuitKeepingTheWorkTo: aPlan because: aReasonOrNil for: anIdentityOrNil from: aFacts [
	"A quit without saving keeps the session's own work since its latest start in a file its next start replays; only work that cannot be read now is lost."

	| aQuit |
	aQuit := self
			add: (GtLQuitImageAction identity: anIdentityOrNil reason: aReasonOrNil)
			to: aPlan
			from: aFacts.
	aQuit beCommitPoint.
	(aFacts at: 'unsavedWorkReadable')
		ifTrue: [ aQuit
				intent: 'the image quits without saving (through the control channel, else TERM to its process tree): what changed in it since its latest save is lost, except its own code changes: its unsaved work ('
						, (self unsavedChangesTextFrom: aFacts)
						, ') is kept for its next start by the last step' ]
		ifFalse: [ aQuit
				intent: 'the image quits without saving (through the control channel, else TERM to its process tree): its unsaved work is lost ('
						, (self unsavedChangesTextFrom: aFacts)
						, '), and all else that changed in it since its latest save';
				beLosing: (self unsavedWorkLossOf: anIdentityOrNil from: aFacts) ].
	self
		addWaitForExitTo: aPlan
		for: anIdentityOrNil
		from: aFacts.
	self addKeepUnsavedWorkTo: aPlan from: aFacts
]

{ #category : 'planning' }
GtLEndImagePlanner >> addWaitForExitTo: aPlan for: anIdentityOrNil from: aFacts [
	^ self
		add: (GtLWaitForImageExitAction identity: anIdentityOrNil)
		to: aPlan
		from: aFacts
]

{ #category : 'accessing' }
GtLEndImagePlanner >> identityFrom: aFacts [
	"The image process the plan is for, or nil."

	^ (aFacts at: 'imageIdentity')
		ifNotNil: [ :aDictionary | GtLProcessIdentity fromDictionary: aDictionary ]
]

{ #category : 'accessing' }
GtLEndImagePlanner >> quitWithoutSavingReasonFrom: aFacts [
	(aFacts at: 'imageAlive') = false ifTrue: [ ^ 'not running: nothing to quit' ].
	^ nil
]

{ #category : 'accessing' }
GtLEndImagePlanner >> unsavedChangesTextFrom: aFacts [
	"For the plan's words only: the count of the own changes is no fact, so a change made while the plan is shown does not make it stale."

	^ aFacts target imageController unsavedChangesText
]

{ #category : 'planning' }
GtLEndImagePlanner >> unsavedWorkLossOf: anIdentityOrNil from: aFacts [
	"What a quit or a kill that cannot keep the image's unsaved work loses: that work, of this work session's image process (the plan's, else the one its facts name)."

	| anIdentity |
	anIdentity := anIdentityOrNil ifNil: [ self identityFrom: aFacts ].
	^ GtLLoss
		what: 'unsaved work'
		of: aFacts target id
		process: anIdentity
		text: 'the unsaved work of the image of ' , aFacts target workSession title
				, (anIdentity
						ifNil: [ '' ]
						ifNotNil: [ ' (pid ' , anIdentity pid printString , ')' ])
]
