"
I am Take it if newer: an agent image loads the workbench image's workbench code only when its own is older.

The image loads the workbench image's packages when it has no workbench code, when its code is of a lower code version ({{gtMethod:GtLAgentImageStartup class>>#codeVersion}}; code that names no code version counts as 0), or when it has the same version but loaded it earlier from a workbench image with another digest, so later fixes of the workbench image reach it. The image's own code (code it did not load from a workbench image) of the same or a higher version stays: I never downgrade it. My rule is {{gtMethod:GtLNewerCodePolicy>>#loadDecisionSourceWithDigest:}}.

I am what a new request proposes, as the right choice for a user who keeps one workbench image and downloads newer GT releases; the workbench image proposes {{gtClass:GtLWorkbenchImageCodePolicy}} instead in a request for a copy of itself, and a spec that names no code policy falls back to that one too ({{gtMethod:GtLWorkSessionSpec>>#codePolicy}}).
"
Class {
	#name : 'GtLNewerCodePolicy',
	#superclass : 'GtLCodePolicy',
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'form' }
GtLNewerCodePolicy class >> formLabel [
	<gtLWorkbenchFormChoice: 20>
	^ 'Take it if newer'
]

{ #category : 'persistence' }
GtLNewerCodePolicy class >> jsonType [
	^ 'newer'
]

{ #category : 'form' }
GtLNewerCodePolicy >> formChoice [
	^ #newer
]

{ #category : 'startup script' }
GtLNewerCodePolicy >> loadDecisionSourceWithDigest: aDigest [
	"Older by code version (code that names no code version counts as 0), or of the same version but loaded from a workbench image with another digest: the image's own code (no loaded digest) of the same or a newer version stays."

	| aVersion |
	aVersion := self workbenchImageCodeVersion printString.
	^ '[ :aRunClass | 
	aRunClass isNil
		ifTrue: [ #load ]
		ifFalse: [ | anImageVersion |
			anImageVersion := (aRunClass respondsTo: #codeVersion)
					ifTrue: [ aRunClass codeVersion ]
					ifFalse: [ 0 ].
			(anImageVersion < ' , aVersion
		, '
				or: [ anImageVersion = ' , aVersion
		, '
					and: [ aRunClass loadedCodeDigest notNil
						and: [ aRunClass loadedCodeDigest ~= ' , aDigest printString
		, ' ] ] ])
				ifTrue: [ #load ]
				ifFalse: [ #keep ] ] ]'
]

{ #category : 'accessing' }
GtLNewerCodePolicy >> summaryText [
	^ 'takes the workbench image''s code if it is newer'
]

{ #category : 'predicting' }
GtLNewerCodePolicy >> undecidedOutcomeFor: anAgentImageCode [
	^ 'loads only when the image''s code is older or missing, or is of the same version loaded from a workbench image with another digest: '
		, self workbenchImageCodeText , '; the image has '
		, anAgentImageCode description
]
