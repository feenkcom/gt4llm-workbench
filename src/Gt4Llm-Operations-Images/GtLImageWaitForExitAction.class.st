"
I am the step that waits until the image process ended, then lets the endpoint forget it.

I run also when the process is gone already, so that the endpoint forgets it; only a restart of the image since the plan was made makes me impossible ({{gtMethod:GtLImageWaitForExitAction>>#checkOn:}}). For an image that is a process, the endpoint terminates its tree (TERM, then KILL) when it outlives the stop timeout, and releases the installation lock once the exit is confirmed ({{gtMethod:GtLProcessImageEndpoint>>#waitForExit:}}).
"
Class {
	#name : 'GtLImageWaitForExitAction',
	#superclass : 'GtLImageStopAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageWaitForExitAction class >> hostIntent [
	^ #stopImage
]

{ #category : 'declaring' }
GtLImageWaitForExitAction class >> jsonType [
	^ 'image.waitForExit'
]

{ #category : 'running' }
GtLImageWaitForExitAction >> checkOn: anEndpoint [
	(self restartProblemIn: anEndpoint)
		ifNotNil: [ :aProblem | ^ GtLCheck impossible: aProblem ].
	^ GtLCheck
		needed: 'it runs also when the process is gone, so the endpoint forgets it'
]

{ #category : 'accessing' }
GtLImageWaitForExitAction >> intent [
	^ 'waits until the image process is gone'
]

{ #category : 'accessing' }
GtLImageWaitForExitAction >> label [
	^ 'Wait until the image process ended'
]

{ #category : 'running' }
GtLImageWaitForExitAction >> performIn: aStep [
	^ (self endpointIn: aStep) waitForExit: aStep
]
