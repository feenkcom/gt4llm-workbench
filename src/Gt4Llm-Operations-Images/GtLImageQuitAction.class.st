"
I am the step that quits the image without saving.

My reason says why the plan quits instead of saving (the image cannot save, or it does not run) and is part of my label. How the image quits is the endpoint's ({{gtMethod:GtLImageEndpoint>>#quit:}}); an image that is a process gets TERM to its process tree ({{gtMethod:GtLProcessImageEndpoint>>#quit:}}). A plan follows me with the wait for the exit ({{gtClass:GtLImageWaitForExitAction}}).
"
Class {
	#name : 'GtLImageQuitAction',
	#superclass : 'GtLImageStopAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageQuitAction class >> hostIntent [
	^ #stopImage
]

{ #category : 'instance creation' }
GtLImageQuitAction class >> identity: aProcessIdentityOrNil reason: aReasonOrNil [
	^ (self identity: aProcessIdentityOrNil)
		reason: aReasonOrNil;
		yourself
]

{ #category : 'declaring' }
GtLImageQuitAction class >> jsonType [
	^ 'image.quit'
]

{ #category : 'declaring' }
GtLImageQuitAction class >> parameters [
	^ super parameters , {GtLParameter named: #reason kind: #string}
]

{ #category : 'accessing' }
GtLImageQuitAction >> label [
	^ (self at: #reason)
		ifNil: [ 'Quit image' ]
		ifNotNil: [ :aReason | 'Quit image (' , aReason , ')' ]
]

{ #category : 'running' }
GtLImageQuitAction >> performIn: aStep [
	^ (self endpointIn: aStep) quit: aStep
]

{ #category : 'accessing' }
GtLImageQuitAction >> reason: aReasonOrNil [
	aReasonOrNil ifNotNil: [ :aReason | self at: #reason put: aReason ]
]
