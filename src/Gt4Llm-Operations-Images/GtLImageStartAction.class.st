"
I am the step that starts the image process of my target.

My check is impossible while an image process of the endpoint is alive. I spawn the image through the endpoint ({{gtMethod:GtLImageEndpoint>>#start:}}) inside one critical section on the resource key of its installation ({{gtMethod:GtLOperationRunner>>#critical:during:}}), so two starts on one installation never interleave.

My step owns the process it spawned ({{gtMethod:GtLOperationStep>>#own:}}) until a commit point hands it over: until then a cancel stops it at once and its undo, a stop of its process tree ({{gtClass:GtLStopProcessTreeAction}}), stops it after a failure, so a failed start never leaves the image running.
"
Class {
	#name : 'GtLImageStartAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageStartAction class >> hostIntent [
	^ #startImage
]

{ #category : 'declaring' }
GtLImageStartAction class >> jsonType [
	^ 'image.start'
]

{ #category : 'running' }
GtLImageStartAction >> checkIn: aStep [
	^ self checkOn: (self endpointIn: aStep)
]

{ #category : 'running' }
GtLImageStartAction >> checkOn: anEndpoint [
	anEndpoint isImageAlive
		ifTrue: [ ^ GtLCheck
				impossible: 'the image process ' , anEndpoint identity printString , ' is alive' ].
	^ GtLCheck needed: 'no image process is alive'
]

{ #category : 'accessing' }
GtLImageStartAction >> intent [
	^ 'spawns the image process; until its control channel is verified, a failure or a cancel stops it again'
]

{ #category : 'accessing' }
GtLImageStartAction >> label [
	^ 'Start image'
]

{ #category : 'running' }
GtLImageStartAction >> performIn: aStep [
	| anEndpoint |
	anEndpoint := self endpointIn: aStep.
	^ aStep environment runner
		critical: anEndpoint installationKey
		during: [ anEndpoint start: aStep ]
]
