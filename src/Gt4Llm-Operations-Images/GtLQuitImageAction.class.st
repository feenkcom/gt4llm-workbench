"
I am the step that quits the image without saving it.

My reason (the image cannot save, or it does not run) says why the plan quits instead of saving, and is part of my label. The image controller does the quit ({{gtMethod:GtLImageController>>#quit:}}: TERM to the process tree of a confirmed identity), and a plan follows me with the wait for the exit ({{gtClass:GtLWaitForImageExitAction}}). What the image did not save is lost.
"
Class {
	#name : 'GtLQuitImageAction',
	#superclass : 'GtLImageStopAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLQuitImageAction class >> hostIntent [
	^ #stopImage
]

{ #category : 'instance creation' }
GtLQuitImageAction class >> identity: aProcessIdentityOrNil reason: aReasonOrNil [
	^ (self identity: aProcessIdentityOrNil)
		reason: aReasonOrNil;
		yourself
]

{ #category : 'declaring' }
GtLQuitImageAction class >> jsonType [
	^ 'image.quit'
]

{ #category : 'declaring' }
GtLQuitImageAction class >> parameters [
	^ super parameters , {GtLActionParameter named: #reason kind: #string}
]

{ #category : 'accessing' }
GtLQuitImageAction >> label [
	^ (self at: #reason)
		ifNil: [ 'Quit image' ]
		ifNotNil: [ :aReason | 'Quit image (' , aReason , ')' ]
]

{ #category : 'running' }
GtLQuitImageAction >> performIn: aContext [
	^ (self controllerIn: aContext) quit: aContext
]

{ #category : 'accessing' }
GtLQuitImageAction >> reason: aReasonOrNil [
	aReasonOrNil ifNotNil: [ :aReason | self at: #reason put: aReason ]
]
