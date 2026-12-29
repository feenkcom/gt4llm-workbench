"
I am the step that waits until the image process ended, then lets the image controller forget it.

I run also when the process is gone already, so that the image controller forgets it; only a restart of the image since the plan was made makes me impossible ({{gtMethod:GtLWaitForImageExitAction>>#checkOn:}}). For an image that is a process, the image controller terminates its tree (TERM, then KILL) when it outlives the stop timeout, and releases the installation lock once the exit is confirmed ({{gtMethod:GtLImageController>>#waitForExit:}}).
"
Class {
	#name : 'GtLWaitForImageExitAction',
	#superclass : 'GtLImageStopAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLWaitForImageExitAction class >> hostIntent [
	^ #stopImage
]

{ #category : 'declaring' }
GtLWaitForImageExitAction class >> jsonType [
	^ 'image.waitForExit'
]

{ #category : 'running' }
GtLWaitForImageExitAction >> checkOn: aController [
	(self restartProblemIn: aController)
		ifNotNil: [ :aProblem | ^ GtLCheckResult impossible: aProblem ].
	^ GtLCheckResult
		needed: 'it runs also when the process is gone, so the image controller forgets it'
]

{ #category : 'accessing' }
GtLWaitForImageExitAction >> intent [
	^ 'waits until the image process is gone'
]

{ #category : 'accessing' }
GtLWaitForImageExitAction >> label [
	^ 'Wait until the image process ended'
]

{ #category : 'running' }
GtLWaitForImageExitAction >> performIn: aContext [
	^ (self controllerIn: aContext) waitForExit: aContext
]
