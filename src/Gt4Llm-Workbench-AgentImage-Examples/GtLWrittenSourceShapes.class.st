"
I am the shapes of a written source on which {{gtMethod:GtLRemoteSourceExamples>>#theWriteCheckFollowsAHelperButNotPerformOrAParameterNoMethodPasses}} shows what the check of written sources catches and what it does not.

Each of my methods gives an evaluation a source in one shape, and its comment says whether the check sees it. I am never run: the check reads my methods.
"
Class {
	#name : 'GtLWrittenSourceShapes',
	#superclass : 'Object',
	#instVars : [
		'source'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Image',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Image'
}

{ #category : 'shapes' }
GtLWrittenSourceShapes >> evaluate: aSource givenByNoMethodOn: anImage [
	"Not caught: no production method passes aSource, so no sender is checked."

	^ anImage evaluate: aSource
]

{ #category : 'shapes' }
GtLWrittenSourceShapes >> evaluateTheSlotOn: anImage [
	"Taken as given: a slot."

	^ anImage evaluate: source
]

{ #category : 'shapes' }
GtLWrittenSourceShapes >> evaluateThroughAHelperOn: anImage [
	"Caught: the helper answers its argument, and its sender passes a literal."

	^ anImage evaluate: (self sourceGiven: 'Smalltalk quit')
]

{ #category : 'shapes' }
GtLWrittenSourceShapes >> evaluateThroughAnAssociationOn: anImage [
	"Not caught: the value of an association that holds a literal, for the same reason."

	^ {'quit' -> 'Smalltalk quit'}
		do: [ :anAssociation | anImage evaluate: anAssociation value ]
]

{ #category : 'shapes' }
GtLWrittenSourceShapes >> evaluateThroughValueOn: anImage [
	"Not caught: a literal sent a message whose production implementors answer a slot (value), which counts as given."

	^ anImage evaluate: 'Smalltalk quit' value
]

{ #category : 'shapes' }
GtLWrittenSourceShapes >> evaluateWithPerformOn: anImage [
	"Not caught: the check sees only literal sends of the evaluation selectors."

	^ anImage perform: #evaluate: with: 'Smalltalk quit'
]

{ #category : 'shapes' }
GtLWrittenSourceShapes >> sourceGiven: aSource [
	^ aSource
]
