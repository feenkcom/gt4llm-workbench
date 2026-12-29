"
I am an action that ends an image: save and quit, quit, kill, or the wait for its exit.

My parameter identity ({{gtClass:GtLImageProcessAction}}) is the process identity (pid and start time) the plan was made for, or nil when the plan ends whatever image process it finds when it runs ({{gtClass:GtLFindLiveImageAction}}). My check ({{gtMethod:GtLImageStopAction>>#checkOn:}}) is impossible when the image controller holds another process than the planned one, because the image restarted since and the plan would end an image it did not show, and satisfied when no image process is alive: there is nothing to end.

My subclasses are {{gtClass:GtLSaveAndQuitImageAction}}, {{gtClass:GtLQuitImageAction}}, {{gtClass:GtLKillImageAction}} and {{gtClass:GtLWaitForImageExitAction}}.
"
Class {
	#name : 'GtLImageStopAction',
	#superclass : 'GtLImageProcessAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'testing' }
GtLImageStopAction class >> isAbstract [
	^ self == GtLImageStopAction
]

{ #category : 'running' }
GtLImageStopAction >> checkOn: aController [
	"Impossible when the image restarted since the plan was made (another process than the planned one), satisfied when no image process is alive (goneText)."

	(self restartProblemIn: aController)
		ifNotNil: [ :aProblem | ^ GtLCheckResult impossible: aProblem ].
	aController isImageAlive ifFalse: [ ^ GtLCheckResult satisfied: self goneText ].
	^ GtLCheckResult needed: aController identity printString , ' is alive'
]

{ #category : 'accessing' }
GtLImageStopAction >> goneText [
	"Why I do nothing when no image process is alive."

	^ 'no image process is alive: nothing to end'
]

{ #category : 'accessing' }
GtLImageStopAction >> problemWithoutIdentity [
	"None: the plan ends whatever image process it finds when it runs (GtLFindLiveImageAction)."

	^ nil
]

{ #category : 'accessing' }
GtLImageStopAction >> textWithoutIdentity [
	^ 'the image process found when it runs'
]
