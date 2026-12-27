"
I am an action that ends an image: save and quit, quit, kill, or the wait for its exit.

My parameter identity is the process identity (pid and start time) the plan was made for, or nil when the plan ends whatever image process it finds when it runs ({{gtClass:GtLImageFindLiveAction}}). My check ({{gtMethod:GtLImageStopAction>>#checkOn:}}) is impossible when the endpoint holds another process than the planned one, because the image restarted since and the plan would end an image it did not show, and satisfied when no image process is alive: there is nothing to end.

My subclasses are {{gtClass:GtLImageSaveAndQuitAction}}, {{gtClass:GtLImageQuitAction}}, {{gtClass:GtLImageKillAction}} and {{gtClass:GtLImageWaitForExitAction}}.
"
Class {
	#name : 'GtLImageStopAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'instance creation' }
GtLImageStopAction class >> identity: aProcessIdentityOrNil [
	"An action for the process the plan was made for; nil when the plan finds the image when it runs."

	^ self new
		identity: aProcessIdentityOrNil;
		yourself
]

{ #category : 'testing' }
GtLImageStopAction class >> isAbstract [
	^ self == GtLImageStopAction
]

{ #category : 'declaring' }
GtLImageStopAction class >> parameters [
	^ {GtLParameter named: #identity kind: #json}
]

{ #category : 'running' }
GtLImageStopAction >> checkIn: aStep [
	^ self checkOn: (self endpointIn: aStep)
]

{ #category : 'running' }
GtLImageStopAction >> checkOn: anEndpoint [
	"Impossible when the image restarted since the plan was made (another process than the planned one), satisfied when no image process is alive (goneText)."

	(self restartProblemIn: anEndpoint)
		ifNotNil: [ :aProblem | ^ GtLCheck impossible: aProblem ].
	anEndpoint isImageAlive ifFalse: [ ^ GtLCheck satisfied: self goneText ].
	^ GtLCheck needed: anEndpoint identity printString , ' is alive'
]

{ #category : 'accessing' }
GtLImageStopAction >> goneText [
	"Why I do nothing when no image process is alive."

	^ 'no image process is alive: nothing to end'
]

{ #category : 'accessing' }
GtLImageStopAction >> heldTextAt: aKey [
	"The process I name, by its pid and start time, or that the plan finds it when it runs."

	aKey asString = 'identity'
		ifTrue: [ ^ self plannedIdentity
				ifNil: [ 'the image process found when it runs' ]
				ifNotNil: [ :anIdentity | anIdentity printString ] ].
	^ super heldTextAt: aKey
]

{ #category : 'accessing' }
GtLImageStopAction >> identity: aProcessIdentityOrNil [
	aProcessIdentityOrNil
		ifNotNil: [ :anIdentity | self at: #identity put: anIdentity asDictionary ]
]

{ #category : 'accessing' }
GtLImageStopAction >> plannedIdentity [
	^ (self at: #identity)
		ifNotNil: [ :aDictionary | GtLProcessIdentity fromDictionary: aDictionary ]
]

{ #category : 'running' }
GtLImageStopAction >> restartProblemIn: anEndpoint [
	"Why the plan's process is not the endpoint's now, or nil."

	| aPlanned aNow |
	aPlanned := self plannedIdentity ifNil: [ ^ nil ].
	aNow := anEndpoint identity ifNil: [ ^ nil ].
	(aNow isSameProcessAs: aPlanned) ifTrue: [ ^ nil ].
	^ 'the image restarted since the plan was made: it was ' , aPlanned printString
		, ', it is ' , aNow printString
]
