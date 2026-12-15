"
I am the code sync that pushes the manager's session packages into the image at every start where the image's loaded code digest differs: the image runs the manager's code, whatever code it had. A spec without a code sync does this, and so does a copy of this manager image by default, so that its unsaved changes reach the copy.
"
Class {
	#name : 'GtLPushCodeSync',
	#superclass : 'GtLCodeSync',
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'form' }
GtLPushCodeSync class >> formLabel [
	<gtLWorkbenchFormChoice: 10>
	^ 'Push the manager''s code'
]

{ #category : 'persistence' }
GtLPushCodeSync class >> jsonType [
	^ 'push'
]

{ #category : 'form' }
GtLPushCodeSync >> formChoice [
	^ #push
]

{ #category : 'startup script' }
GtLPushCodeSync >> loadDecisionSourceWithDigest: aDigest [
	^ '[ :aRunClass | (aRunClass isNil or: [ aRunClass loadedCodeDigest ~= '
		, aDigest printString , ' ]) ifTrue: [ #load ] ifFalse: [ #keep ] ]'
]

{ #category : 'accessing' }
GtLPushCodeSync >> summaryText [
	^ 'the manager''s code pushed'
]

{ #category : 'predicting' }
GtLPushCodeSync >> undecidedOutcomeFor: aSessionImageCode [
	^ self managerCodeText
		, ' is pushed at every start where the image''s differs; the image has '
		, aSessionImageCode description
]
