"
I am the answer of an action's check: satisfied, needed or impossible, with a reason.

{{gtMethod:GtLAction>>#checkIn:}} answers me before a step acts. Satisfied means the change is there already: the step is skipped, my reason is journaled, and the outputs I carry ({{gtMethod:GtLCheck class>>#satisfied:outputs:}}) are the step's outputs. Needed means the step acts. Impossible means the step fails without acting.
"
Class {
	#name : 'GtLCheck',
	#superclass : 'Object',
	#instVars : [
		'state',
		'reason',
		'outputs'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLCheck class >> fromRecord: aDictionary [
	^ self new setState: (aDictionary at: 'state') asSymbol reason: (aDictionary at: 'reason')
]

{ #category : 'instance creation' }
GtLCheck class >> impossible: aReason [
	^ self new setState: #impossible reason: aReason
]

{ #category : 'instance creation' }
GtLCheck class >> needed: aReason [
	^ self new setState: #needed reason: aReason
]

{ #category : 'instance creation' }
GtLCheck class >> satisfied: aReason [
	^ self new setState: #satisfied reason: aReason
]

{ #category : 'instance creation' }
GtLCheck class >> satisfied: aReason outputs: aDictionary [
	"Already so, and what the step would have answered: a later step reads these outputs as if the step had run (Plan again after a restart skips the step that bound the ports)."

	^ (self satisfied: aReason) setOutputs: aDictionary
]

{ #category : 'converting' }
GtLCheck >> asRecord [
	^ OrderedDictionary new
		at: 'reason' put: reason;
		at: 'state' put: state asString;
		yourself
]

{ #category : 'testing' }
GtLCheck >> isImpossible [
	^ state = #impossible
]

{ #category : 'testing' }
GtLCheck >> isNeeded [
	^ state = #needed
]

{ #category : 'testing' }
GtLCheck >> isSatisfied [
	^ state = #satisfied
]

{ #category : 'accessing' }
GtLCheck >> outputs [
	^ outputs ifNil: [ Dictionary new ]
]

{ #category : 'printing' }
GtLCheck >> printOn: aStream [
	aStream nextPutAll: state; nextPutAll: ': '; nextPutAll: reason asString
]

{ #category : 'accessing' }
GtLCheck >> reason [
	^ reason
]

{ #category : 'initialization' }
GtLCheck >> setOutputs: aDictionary [
	outputs := aDictionary
]

{ #category : 'initialization' }
GtLCheck >> setState: aSymbol reason: aString [
	state := aSymbol.
	reason := aString
]

{ #category : 'accessing' }
GtLCheck >> state [
	^ state
]
