"
I am what a step of a plan loses: the work lost (what), of which target (a work session) and of which process (pid and start time), and the sentence a person reads (text).

A plan's losses ({{gtMethod:GtLPlan>>#losses}}) are what a person confirms when the plan is shown. Two of me are equal when they lose the same work of the same target and process, whatever their text says, so a plan made again later is compared with the plan shown by what it loses ({{gtMethod:GtLWorkSession>>#submitChild:of:losingAtMost:}}, {{gtMethod:GtLStopAll>>#runOwnPass}}): the unsaved work of another image process is another loss, and the same loss told with another reason is the same. A step marks its loss with {{gtMethod:GtLPlanStep>>#beLosing:}}; every planner names the work session, and the process when there is one. A loss of no target, known only by its text ({{gtMethod:GtLLoss class>>#text:}}), is compared by its text alone; only the examples and the invariant checker make one, for plans of no work session. I am a record of the plan, so the digest of a plan covers me.
"
Class {
	#name : 'GtLLoss',
	#superclass : 'Object',
	#instVars : [
		'what',
		'targetId',
		'pid',
		'startTime',
		'text'
	],
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'instance creation' }
GtLLoss class >> fromRecord: aDictionary [
	^ self new
		setWhat: (aDictionary at: 'what')
		targetId: (aDictionary at: 'of' ifAbsent: [ nil ])
		pid: (aDictionary at: 'pid' ifAbsent: [ nil ])
		startTime: (aDictionary at: 'startTime' ifAbsent: [ nil ])
		text: (aDictionary at: 'text')
]

{ #category : 'instance creation' }
GtLLoss class >> text: aText [
	"A loss of no target or process, whose text is its work: two of them are the same when their texts are. Only the examples and the invariant checker make them, for plans of no work session; the planners name the target, and the process when there is one."

	^ self
		what: aText
		of: nil
		process: nil
		text: aText
]

{ #category : 'instance creation' }
GtLLoss class >> what: aString of: aTargetId process: anIdentityOrNil text: aText [
	^ self new
		setWhat: aString
		targetId: aTargetId
		pid: (anIdentityOrNil ifNotNil: [ :anIdentity | anIdentity pid ])
		startTime: (anIdentityOrNil ifNotNil: [ :anIdentity | anIdentity startTime ])
		text: aText
]

{ #category : 'comparing' }
GtLLoss >> = anObject [
	"The same work of the same target and process; the text is not compared."

	^ self class == anObject class
		and: [ what = anObject what
				and: [ targetId = anObject targetId
						and: [ pid = anObject pid and: [ startTime = anObject startTime ] ] ] ]
]

{ #category : 'converting' }
GtLLoss >> asRecord [
	^ OrderedDictionary new
		at: 'what' put: what;
		at: 'of' put: targetId;
		at: 'pid' put: pid;
		at: 'startTime' put: startTime;
		at: 'text' put: text;
		yourself
]

{ #category : 'views' }
GtLLoss >> gtLossFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Loss';
		priority: 10;
		question: 'What does this step lose, of which target and process, and how is it told?';
		items: [ {'What' -> what.
				'Of' -> targetId.
				'Process'
					-> (pid
							ifNil: [ '' ]
							ifNotNil: [ 'pid ' , pid printString , ' (started ' , startTime asString , ')' ]).
				'Text' -> text} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ]
]

{ #category : 'comparing' }
GtLLoss >> hash [
	^ (what hash bitXor: targetId hash) bitXor: pid hash
]

{ #category : 'accessing' }
GtLLoss >> pid [
	^ pid
]

{ #category : 'printing' }
GtLLoss >> printOn: aStream [
	aStream nextPutAll: text
]

{ #category : 'initialization' }
GtLLoss >> setWhat: aString targetId: aTargetId pid: aPid startTime: aStartTime text: aText [
	what := aString.
	targetId := aTargetId.
	pid := aPid.
	startTime := aStartTime.
	text := aText
]

{ #category : 'accessing' }
GtLLoss >> startTime [
	^ startTime
]

{ #category : 'accessing' }
GtLLoss >> targetId [
	^ targetId
]

{ #category : 'accessing' }
GtLLoss >> text [
	^ text
]

{ #category : 'accessing' }
GtLLoss >> what [
	^ what
]
