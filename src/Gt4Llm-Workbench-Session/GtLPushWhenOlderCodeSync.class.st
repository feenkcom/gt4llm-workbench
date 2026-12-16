"
I am the code sync that pushes the manager's packages only when the image's workbench code is older by code version (GtLStartupRun class>>codeVersion; code without a version counts as 0, an image without workbench code as older), or when it has the same version but was pushed by a manager with another digest. The image's own code (no pushed digest) is never replaced by code of the same or a lower version: no downgrade. I am the default wherever the manager does not know that the image's code is its own.
"
Class {
	#name : 'GtLPushWhenOlderCodeSync',
	#superclass : 'GtLCodeSync',
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'form' }
GtLPushWhenOlderCodeSync class >> formLabel [
	<gtLWorkbenchFormChoice: 20>
	^ 'Push when the image''s code is older'
]

{ #category : 'persistence' }
GtLPushWhenOlderCodeSync class >> jsonType [
	^ 'pushWhenOlder'
]

{ #category : 'form' }
GtLPushWhenOlderCodeSync >> formChoice [
	^ #pushWhenOlder
]

{ #category : 'startup script' }
GtLPushWhenOlderCodeSync >> loadDecisionSourceWithDigest: aDigest [
	"Older by code version (code from before code versions counts as 0), or of the same version but pushed by a manager with another digest: the image's own code (no pushed digest) of the same or a newer version stays."

	| aVersion |
	aVersion := self managerCodeVersion printString.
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
GtLPushWhenOlderCodeSync >> summaryText [
	^ 'the manager''s code pushed only when the image''s code is older'
]

{ #category : 'predicting' }
GtLPushWhenOlderCodeSync >> undecidedOutcomeFor: aSessionImageCode [
	^ self managerCodeText
		, ' is pushed at the start only when the image''s code is older or missing; the image has '
		, aSessionImageCode description
]
