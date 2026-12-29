"
I am how far a running step got, as its action last said: how much is done, of how much, counted in what; a value.

An action says it with {{gtMethod:GtLStepContext>>#progress:of:unit:}}, which makes a new one of me, so a reader in another process never sees a done of one report with the total of another. The Steps view and the progress bar show my {{gtMethod:GtLStepProgress>>#text}} and {{gtMethod:GtLStepProgress>>#fraction}}, and the stepEnded line keeps my text. {{gtMethod:GtLStepProgress class>>#none}} is the progress of a step whose action says none.
"
Class {
	#name : 'GtLStepProgress',
	#superclass : 'Object',
	#instVars : [
		'done',
		'total',
		'unit'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLStepProgress class >> done: aDone of: aTotal unit: aUnit [
	^ self new
		setDone: aDone
		total: aTotal
		unit: aUnit
]

{ #category : 'instance creation' }
GtLStepProgress class >> none [
	"The progress of a step whose action said none."

	^ self new
		setDone: nil
		total: nil
		unit: nil
]

{ #category : 'accessing' }
GtLStepProgress >> done [
	^ done
]

{ #category : 'accessing' }
GtLStepProgress >> fraction [
	"Between 0 and 1, or nil without a total."

	(total isNil or: [ total = 0 or: [ done isNil ] ]) ifTrue: [ ^ nil ].
	^ (done / total) asFloat min: 1.0
]

{ #category : 'views' }
GtLStepProgress >> gtProgressFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Progress';
		question: 'How far did the step get, of how much, counted in what?';
		priority: 5;
		items: [ {'Done' -> done.
				'Of' -> total.
				'Unit' -> unit.
				'Fraction' -> self fraction.
				'Shown as' -> self text} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 100;
		column: 'Value' text: [ :each | GtLViewText of: each value ]
]

{ #category : 'printing' }
GtLStepProgress >> printOn: aStream [
	aStream nextPutAll: (self text ifEmpty: [ 'no progress' ])
]

{ #category : 'initialization' }
GtLStepProgress >> setDone: aDone total: aTotal unit: aUnit [
	done := aDone.
	total := aTotal.
	unit := aUnit
]

{ #category : 'accessing' }
GtLStepProgress >> text [
	"As the Steps view and the stepEnded line show it: bytes in MB, else the count and its unit; empty for none."

	total
		ifNil: [ done ifNil: [ ^ '' ].
			unit = #bytes ifTrue: [ ^ (done / 1048576) rounded printString , ' MB' ].
			^ done printString , ' ' , (unit ifNil: [ '' ]) ].
	unit = #bytes
		ifTrue: [ ^ (done / 1048576) rounded printString , ' / '
				, (total / 1048576) rounded printString , ' MB' ].
	^ done printString , ' / ' , total printString , ' ' , (unit ifNil: [ '' ])
]

{ #category : 'accessing' }
GtLStepProgress >> total [
	"nil when the action does not know how much there is to do."

	^ total
]

{ #category : 'accessing' }
GtLStepProgress >> unit [
	"What done and total count, such as #bytes or #files; nil when they are plain counts."

	^ unit
]
