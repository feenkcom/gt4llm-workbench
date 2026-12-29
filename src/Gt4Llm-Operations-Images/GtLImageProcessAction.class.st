"
I am an image action for the image process its plan was made for: my parameter identity is that process's identity (pid and start time), or nil.

I hold what such an action shares: the identity of the plan ({{gtMethod:GtLImageProcessAction>>#plannedIdentity}}), its text in the plan, and the check that the image did not restart since the plan was made ({{gtMethod:GtLImageProcessAction>>#restartProblemIn:}}): when the image controller holds another process than the planned one, the action would act on an image the plan did not show, so its check is impossible. My subclasses say what a plan without an identity means ({{gtMethod:GtLImageProcessAction>>#problemWithoutIdentity}}, {{gtMethod:GtLImageProcessAction>>#textWithoutIdentity}}): {{gtClass:GtLImageStopAction}} ends whatever image process it finds when it runs, {{gtClass:GtLImageInterruptAction}} refuses.
"
Class {
	#name : 'GtLImageProcessAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'instance creation' }
GtLImageProcessAction class >> identity: aProcessIdentityOrNil [
	"An action for the process the plan was made for; nil when the plan names none."

	^ self new
		identity: aProcessIdentityOrNil;
		yourself
]

{ #category : 'testing' }
GtLImageProcessAction class >> isAbstract [
	^ self == GtLImageProcessAction
]

{ #category : 'declaring' }
GtLImageProcessAction class >> parameters [
	^ {GtLActionParameter named: #identity kind: #json}
]

{ #category : 'running' }
GtLImageProcessAction >> checkIn: aContext [
	^ self checkOn: (self controllerIn: aContext)
]

{ #category : 'running' }
GtLImageProcessAction >> checkOn: aController [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLImageProcessAction >> heldTextAt: aKey [
	"The process I name, by its pid and start time."

	aKey asString = 'identity'
		ifTrue: [ ^ self plannedIdentity
				ifNil: [ self textWithoutIdentity ]
				ifNotNil: [ :anIdentity | anIdentity printString ] ].
	^ super heldTextAt: aKey
]

{ #category : 'accessing' }
GtLImageProcessAction >> identity: aProcessIdentityOrNil [
	aProcessIdentityOrNil
		ifNotNil: [ :anIdentity | self at: #identity put: anIdentity asDictionary ]
]

{ #category : 'accessing' }
GtLImageProcessAction >> plannedIdentity [
	^ (self at: #identity)
		ifNotNil: [ :aDictionary | GtLProcessIdentity fromDictionary: aDictionary ]
]

{ #category : 'accessing' }
GtLImageProcessAction >> problemWithoutIdentity [
	"Why a plan that names no image process cannot run me, or nil when it may."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLImageProcessAction >> restartProblemIn: aController [
	"Why the plan's process is not the image controller's now, or nil; for a plan without an identity, problemWithoutIdentity."

	| aPlanned aNow |
	aPlanned := self plannedIdentity ifNil: [ ^ self problemWithoutIdentity ].
	aNow := aController identity ifNil: [ ^ nil ].
	(aNow isSameProcessAs: aPlanned) ifTrue: [ ^ nil ].
	^ 'the image restarted since the plan was made: it was ' , aPlanned printString
		, ', it is ' , aNow printString
]

{ #category : 'accessing' }
GtLImageProcessAction >> textWithoutIdentity [
	"What the plan shows for my identity when it names none."

	^ self subclassResponsibility
]
