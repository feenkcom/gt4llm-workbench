"
I am the answer of an action's check: satisfied, needed or impossible, with a reason.

{{gtMethod:GtLAction>>#checkIn:}} answers me before a step acts. Satisfied means the change is there already: the step is skipped, my reason is journaled, and the outputs I carry ({{gtMethod:GtLCheckResult class>>#satisfied:outputs:}}) are the step's outputs. Needed means the step acts. Impossible means the step fails without acting.
"
Class {
	#name : 'GtLCheckResult',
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
GtLCheckResult class >> fromRecord: aDictionary [
	^ self new setState: (aDictionary at: 'state') asSymbol reason: (aDictionary at: 'reason')
]

{ #category : 'instance creation' }
GtLCheckResult class >> impossible: aReason [
	^ self new setState: #impossible reason: aReason
]

{ #category : 'instance creation' }
GtLCheckResult class >> needed: aReason [
	^ self new setState: #needed reason: aReason
]

{ #category : 'instance creation' }
GtLCheckResult class >> satisfied: aReason [
	^ self new setState: #satisfied reason: aReason
]

{ #category : 'instance creation' }
GtLCheckResult class >> satisfied: aReason outputs: aDictionary [
	"Already so, and what the step would have answered: a later step reads these outputs as if the step had run (Plan again after a restart skips the step that bound the ports)."

	^ (self satisfied: aReason) setOutputs: aDictionary
]

{ #category : 'converting' }
GtLCheckResult >> asRecord [
	^ OrderedDictionary new
		at: 'reason' put: reason;
		at: 'state' put: state asString;
		yourself
]

{ #category : 'views' }
GtLCheckResult >> gtCheckFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Check';
		priority: 5;
		question: 'Did the step''s check find it satisfied, needed or impossible, why, and which outputs does a satisfied step give without running?';
		items: [ {'State' -> state.
				'Reason' -> reason} , self outputs associations ];
		column: 'Fact'
			text: [ :each | each key asString ]
			width: 140;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLCheckResult >> isImpossible [
	^ state = #impossible
]

{ #category : 'testing' }
GtLCheckResult >> isNeeded [
	^ state = #needed
]

{ #category : 'testing' }
GtLCheckResult >> isSatisfied [
	^ state = #satisfied
]

{ #category : 'accessing' }
GtLCheckResult >> outputs [
	^ outputs ifNil: [ Dictionary new ]
]

{ #category : 'printing' }
GtLCheckResult >> printOn: aStream [
	aStream nextPutAll: state; nextPutAll: ': '; nextPutAll: reason asString
]

{ #category : 'accessing' }
GtLCheckResult >> reason [
	^ reason
]

{ #category : 'initialization' }
GtLCheckResult >> setOutputs: aDictionary [
	outputs := aDictionary
]

{ #category : 'initialization' }
GtLCheckResult >> setState: aSymbol reason: aString [
	state := aSymbol.
	reason := aString
]

{ #category : 'accessing' }
GtLCheckResult >> state [
	^ state
]
