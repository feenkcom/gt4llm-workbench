"
I am an action given as a label and a block, for examples that need a step of their own without a class for it.

My step runs my block with the step ({{gtMethod:GtLBlockAction>>#performIn:}}). My record keeps only my label ({{gtMethod:GtLBlockAction>>#asRecord}}), never my block: a plan that holds me is not serialisable, and read back from its journal my record is unresolved, so it never runs again. That is why I am for examples only: a real step is a typed action whose record says all it needs ({{gtClass:GtLAction}}).

Make me with {{gtMethod:GtLBlockAction class>>#label:do:}}. The examples here and those of the packages built on the core use me.
"
Class {
	#name : 'GtLBlockAction',
	#superclass : 'GtLAction',
	#instVars : [
		'label',
		'block'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLBlockAction class >> label: aString do: aBlock [
	^ self new setLabel: aString block: aBlock
]

{ #category : 'persistence' }
GtLBlockAction class >> typeProblem [
	"I am not serialisable: a plan that holds me is never read back, so I have no type of my own."

	^ nil
]

{ #category : 'converting' }
GtLBlockAction >> asRecord [
	"My label, never my block."

	^ GtLJson
		canonical: (Dictionary new
				at: 'type' put: 'block';
				at: 'label' put: label;
				yourself)
]

{ #category : 'testing' }
GtLBlockAction >> isSerialisable [
	^ false
]

{ #category : 'accessing' }
GtLBlockAction >> label [
	^ label
]

{ #category : 'running' }
GtLBlockAction >> performIn: aStep [
	^ block value: aStep
]

{ #category : 'initialization' }
GtLBlockAction >> setLabel: aString block: aBlock [
	label := aString.
	block := aBlock
]
