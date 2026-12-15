"
I am the code sync of an image that keeps its own workbench code: the manager pushes nothing. An image without workbench code cannot start this way: validation refuses it when the manager knows that the image has none (a release older than the first one with the workbench), and the startup script fails with the reason otherwise.
"
Class {
	#name : 'GtLNoCodeSync',
	#superclass : 'GtLCodeSync',
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'form' }
GtLNoCodeSync class >> formLabel [
	<gtLWorkbenchFormChoice: 30>
	^ 'The image''s own code'
]

{ #category : 'persistence' }
GtLNoCodeSync class >> jsonType [
	^ 'none'
]

{ #category : 'form' }
GtLNoCodeSync >> formChoice [
	^ #none
]

{ #category : 'startup script' }
GtLNoCodeSync >> loadDecisionSourceWithDigest: aDigest [
	^ '[ :aRunClass | aRunClass isNil ifTrue: [ #refuse ] ifFalse: [ #keep ] ]'
]

{ #category : 'accessing' }
GtLNoCodeSync >> summaryText [
	^ 'the image''s own code'
]

{ #category : 'predicting' }
GtLNoCodeSync >> undecidedOutcomeFor: aSessionImageCode [
	^ 'the image keeps its own workbench code, and the start fails if it has none; the image has '
		, aSessionImageCode description
]
