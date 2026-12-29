"
I am the step that starts the image process of my target.

My check is impossible while an image process of the image controller is alive. I spawn the image through the image controller ({{gtMethod:GtLImageController>>#start:}}) inside one critical section on the resource key of its installation ({{gtMethod:GtLOperationRunner>>#critical:during:}}), so two starts on one installation never interleave.

My step owns the process it spawned ({{gtMethod:GtLStepContext>>#own:}}) until a commit point hands it over: until then a cancel stops it at once and its undo, a stop of its process tree ({{gtClass:GtLStopProcessTreeAction}}), stops it after a failure, so a failed start never leaves the image running.
"
Class {
	#name : 'GtLStartImageAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLStartImageAction class >> hostIntent [
	^ #startImage
]

{ #category : 'declaring' }
GtLStartImageAction class >> jsonType [
	^ 'image.start'
]

{ #category : 'running' }
GtLStartImageAction >> checkIn: aContext [
	^ self checkOn: (self controllerIn: aContext)
]

{ #category : 'running' }
GtLStartImageAction >> checkOn: aController [
	aController isImageAlive
		ifTrue: [ ^ GtLCheckResult
				impossible: 'the image process ' , aController identity printString , ' is alive' ].
	^ GtLCheckResult needed: 'no image process is alive'
]

{ #category : 'accessing' }
GtLStartImageAction >> intent [
	^ 'spawns the image process; until its control channel is verified, a failure or a cancel stops it again'
]

{ #category : 'accessing' }
GtLStartImageAction >> label [
	^ 'Start image'
]

{ #category : 'running' }
GtLStartImageAction >> performIn: aContext [
	| aController |
	aController := self controllerIn: aContext.
	^ aContext environment runner
		critical: aController installationKey
		during: [ aController start: aContext ]
]
