"
I am an action that interrupts the busy process of an image through the image's watchdog.

The watchdog is a process of the image just below the timer's priority, above the process that keeps the image from answering, so it can suspend that process. My parameter identity is the process identity (pid and start time) of the image the plan was made for. My check is impossible when no image process is alive, or when the endpoint holds another process than the plan's, because the image restarted since.

My subclasses are the two steps of an interrupt: the request ({{gtClass:GtLImageRequestInterruptAction}}) and the wait for the watchdog's report ({{gtClass:GtLImageWaitForInterruptReportAction}}).
"
Class {
	#name : 'GtLImageInterruptAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'instance creation' }
GtLImageInterruptAction class >> identity: aProcessIdentity [
	^ self new
		identity: aProcessIdentity;
		yourself
]

{ #category : 'testing' }
GtLImageInterruptAction class >> isAbstract [
	^ self == GtLImageInterruptAction
]

{ #category : 'declaring' }
GtLImageInterruptAction class >> parameters [
	^ {GtLParameter named: #identity kind: #json}
]

{ #category : 'running' }
GtLImageInterruptAction >> checkIn: aStep [
	^ self checkOn: (self endpointIn: aStep)
]

{ #category : 'running' }
GtLImageInterruptAction >> checkOn: anEndpoint [
	"Impossible when no image process is alive, or when it is another process than the planned one (the image restarted since)."

	anEndpoint isImageAlive
		ifFalse: [ ^ GtLCheck
				impossible: 'no image process is alive: there is no busy process to interrupt' ].
	(self restartProblemIn: anEndpoint)
		ifNotNil: [ :aProblem | ^ GtLCheck impossible: aProblem ].
	^ GtLCheck needed: anEndpoint identity printString , ' is alive'
]

{ #category : 'accessing' }
GtLImageInterruptAction >> heldTextAt: aKey [
	"The process I name, by its pid and start time."

	aKey asString = 'identity'
		ifTrue: [ ^ self plannedIdentity
				ifNil: [ 'no image process' ]
				ifNotNil: [ :anIdentity | anIdentity printString ] ].
	^ super heldTextAt: aKey
]

{ #category : 'accessing' }
GtLImageInterruptAction >> identity: aProcessIdentityOrNil [
	aProcessIdentityOrNil
		ifNotNil: [ :anIdentity | self at: #identity put: anIdentity asDictionary ]
]

{ #category : 'accessing' }
GtLImageInterruptAction >> plannedIdentity [
	^ (self at: #identity)
		ifNotNil: [ :aDictionary | GtLProcessIdentity fromDictionary: aDictionary ]
]

{ #category : 'running' }
GtLImageInterruptAction >> restartProblemIn: anEndpoint [
	"Why the plan's process is not the endpoint's now, or nil."

	| aPlanned aNow |
	aPlanned := self plannedIdentity ifNil: [ ^ 'the plan names no image process' ].
	aNow := anEndpoint identity ifNil: [ ^ nil ].
	(aNow isSameProcessAs: aPlanned) ifTrue: [ ^ nil ].
	^ 'the image restarted since the plan was made: it was ' , aPlanned printString
		, ', it is ' , aNow printString
]
