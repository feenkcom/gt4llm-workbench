"
I am one example method with its `<gtLRequirement:>` pragma, as a {{gtClass:GtLRequirementCoverage}} sees it.

I know the ids the pragma's text starts with ({{gtMethod:GtLCoveredExample>>#requirementIds}}) and the sentence after them, what the example shows ({{gtMethod:GtLCoveredExample>>#sentence}}). {{gtMethod:GtLCoveredExample>>#run}} runs the example and answers #passed, #failed or #error; a live example (its class name says Live) downloads GT and starts real images and agents, so a coverage never runs it in a batch ({{gtMethod:GtLCoveredExample>>#isLive}}).
"
Class {
	#name : 'GtLCoveredExample',
	#superclass : 'Object',
	#instVars : [
		'method',
		'tagText',
		'requirementIds',
		'sentence'
	],
	#category : 'Gt4Llm-Workbench-Requirements-Model',
	#package : 'Gt4Llm-Workbench-Requirements',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLCoveredExample class >> method: aMethod catalog: aCatalog [
	^ self new setMethod: aMethod catalog: aCatalog
]

{ #category : 'coverage' }
GtLCoveredExample >> coverageChildrenIn: aCoverage [
	^ #()
]

{ #category : 'coverage' }
GtLCoveredExample >> coverageLabelIn: aCoverage [
	^ self name
]

{ #category : 'coverage' }
GtLCoveredExample >> coverageObject [
	^ method
]

{ #category : 'coverage' }
GtLCoveredExample >> coverageResultIn: aCoverage [
	^ aCoverage resultTextOf: self
]

{ #category : 'coverage' }
GtLCoveredExample >> coverageTitleIn: aCoverage [
	^ sentence
]

{ #category : 'views' }
GtLCoveredExample >> gtExampleFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Example';
		priority: 5;
		question: 'Which example is this, which requirements does it name, and what does it say it shows?';
		items: [ {'Method' -> method.
				'Requirements' -> requirementIds.
				'Shows' -> sentence} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value'
			text: [ :each | 
				each value
					ifNil: [ '' ]
					ifNotNil: [ :aValue | 
						aValue isString
							ifTrue: [ aValue ]
							ifFalse: [ ', '
									join: (aValue isCollection
											ifTrue: [ aValue collect: [ :x | x asString ] ]
											ifFalse: [ {aValue printString} ]) ] ] ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLCoveredExample >> isLive [
	"Live examples download GT and start real images and agents: they run one by one, on purpose, never in a batch."

	^ method methodClass name includesSubstring: 'Live'
]

{ #category : 'accessing' }
GtLCoveredExample >> method [
	^ method
]

{ #category : 'accessing' }
GtLCoveredExample >> name [
	^ method methodClass name , '>>' , method selector
]

{ #category : 'printing' }
GtLCoveredExample >> printOn: aStream [
	aStream nextPutAll: self name
]

{ #category : 'accessing' }
GtLCoveredExample >> requirementIds [
	^ requirementIds
]

{ #category : 'running' }
GtLCoveredExample >> run [
	"Answers #passed, #failed or #error."

	| aResult |
	aResult := [ method gtExample run ] on: Error do: [ :anError | ^ #error ].
	aResult isSuccess ifTrue: [ ^ #passed ].
	aResult isFailure ifTrue: [ ^ #failed ].
	^ #error
]

{ #category : 'accessing' }
GtLCoveredExample >> sentence [
	"What the tag says the example shows."

	^ sentence
]

{ #category : 'initialization' }
GtLCoveredExample >> setMethod: aMethod catalog: aCatalog [
	method := aMethod.
	tagText := ' '
			join: ((aMethod pragmas select: [ :each | each selector = #gtLRequirement: ])
					collect: [ :each | each arguments first asString ]).
	requirementIds := aCatalog idsIn: tagText.
	sentence := aCatalog sentenceIn: tagText
]

{ #category : 'accessing' }
GtLCoveredExample >> tagText [
	^ tagText
]
