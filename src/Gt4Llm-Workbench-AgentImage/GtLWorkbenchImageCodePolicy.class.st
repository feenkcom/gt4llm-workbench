"
I am Take the workbench image's code: an agent image runs exactly the workbench image's workbench code.

At every start where the image's loaded code digest differs from the workbench image's, the image loads the workbench image's workbench packages, whatever code it had, newer code included: this is the choice that downgrades on purpose ({{gtMethod:GtLCodePolicy>>#outcomeFor:}} says so). My rule is {{gtMethod:GtLWorkbenchImageCodePolicy>>#loadDecisionSourceWithDigest:}}.

I am the fallback of a spec that names no code policy ({{gtMethod:GtLWorkSessionSpec>>#codePolicy}}), and the workbench image proposes me in a new request for a copy of itself, so that its unsaved changes reach the copy; every other new request proposes {{gtClass:GtLNewerCodePolicy}}.
"
Class {
	#name : 'GtLWorkbenchImageCodePolicy',
	#superclass : 'GtLCodePolicy',
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'form' }
GtLWorkbenchImageCodePolicy class >> formLabel [
	<gtLWorkbenchFormChoice: 10>
	^ 'Take the workbench image''s code'
]

{ #category : 'persistence' }
GtLWorkbenchImageCodePolicy class >> jsonType [
	^ 'workbenchImage'
]

{ #category : 'form' }
GtLWorkbenchImageCodePolicy >> formChoice [
	^ #workbenchImage
]

{ #category : 'startup script' }
GtLWorkbenchImageCodePolicy >> loadDecisionSourceWithDigest: aDigest [
	^ '[ :aRunClass | (aRunClass isNil or: [ aRunClass loadedCodeDigest ~= '
		, aDigest printString , ' ]) ifTrue: [ #load ] ifFalse: [ #keep ] ]'
]

{ #category : 'accessing' }
GtLWorkbenchImageCodePolicy >> summaryText [
	^ 'takes the workbench image''s code'
]

{ #category : 'predicting' }
GtLWorkbenchImageCodePolicy >> undecidedOutcomeFor: anAgentImageCode [
	(self isDowngradeOf: anAgentImageCode)
		ifTrue: [ ^ self downgradeTextFor: anAgentImageCode ].
	^ 'loads at every start where the image''s code differs: ' , self workbenchImageCodeText
		, '; the image has ' , anAgentImageCode description
]
