"
I mark an agent folder as trusted in the config.toml of a Codex home, so that Codex loads the folder's .codex/config.toml and .codex/hooks.json: I append [projects.""<folder>""] with trust_level = ""trusted"" when the file has no table of that folder, and answer the exact text appended, which the agent folder's manifest records. Untrusting removes that text only if it is still there as appended; a table the user had is never touched, and every other byte of the file stays.
"
Class {
	#name : 'GtLCodexTrustFile',
	#superclass : 'Object',
	#instVars : [
		'file'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLCodexTrustFile class >> on: aFile [
	^ self new setFile: aFile
]

{ #category : 'accessing' }
GtLCodexTrustFile >> blockFor: aPath [
	^ (self headerFor: aPath) , String lf , 'trust_level = "trusted"' , String lf
]

{ #category : 'accessing' }
GtLCodexTrustFile >> contents [
	^ file exists ifTrue: [ file contents ] ifFalse: [ '' ]
]

{ #category : 'accessing' }
GtLCodexTrustFile >> file [
	^ file
]

{ #category : 'testing' }
GtLCodexTrustFile >> hasTableFor: aPath [
	"A table of the path in any spelling the user may have written it: with spaces, or the path in single quotes."

	| theForms |
	theForms := {self headerFor: aPath.
			'[projects.''' , aPath , ''']'}
			collect: [ :each | each reject: [ :aCharacter | aCharacter isSeparator ] ].
	^ self contents lines
		anySatisfy: [ :aLine | theForms includes: (aLine reject: [ :aCharacter | aCharacter isSeparator ]) ]
]

{ #category : 'accessing' }
GtLCodexTrustFile >> headerFor: aPath [
	^ '[projects.' , (GtLTomlWriter quoted: aPath) , ']'
]

{ #category : 'testing' }
GtLCodexTrustFile >> isTrusted: aPath [
	"A table with trust_level = ""untrusted"" (or none) does not trust the folder: Codex ignores its .codex files."

	^ (self trustLevelFor: aPath) = 'trusted'
]

{ #category : 'initialization' }
GtLCodexTrustFile >> setFile: aFile [
	file := aFile
]

{ #category : 'changing' }
GtLCodexTrustFile >> trust: aPath [
	"Appends the trusted table of aPath unless the file has one; answers the text appended, which untrust: removes again, or nil when the table was there."

	| aContents anAdded |
	(self hasTableFor: aPath) ifTrue: [ ^ nil ].
	aContents := self contents.
	anAdded := (aContents isEmpty
			ifTrue: [ '' ]
			ifFalse: [ (aContents endsWith: String lf)
					ifTrue: [ String lf ]
					ifFalse: [ String lf , String lf ] ]) , (self blockFor: aPath).
	(GtLAtomicFile on: file) write: aContents , anAdded.
	^ anAdded
]

{ #category : 'accessing' }
GtLCodexTrustFile >> trustLevelFor: aPath [
	"The trust_level of the table of aPath, as written, or nil without a table or without that key."

	| theForms inTable |
	theForms := {self headerFor: aPath.
			'[projects.''' , aPath , ''']'}
			collect: [ :each | each reject: [ :aCharacter | aCharacter isSeparator ] ].
	inTable := false.
	self contents lines
		do: [ :aLine | 
			| aCompact |
			aCompact := aLine reject: [ :aCharacter | aCharacter isSeparator ].
			(aCompact beginsWith: '[')
				ifTrue: [ inTable := theForms includes: aCompact ]
				ifFalse: [ (inTable and: [ aCompact beginsWith: 'trust_level=' ])
						ifTrue: [ ^ (aCompact allButFirst: 'trust_level=' size)
								reject: [ :aCharacter | aCharacter = $" or: [ aCharacter = $' ] ] ] ] ].
	^ nil
]

{ #category : 'changing' }
GtLCodexTrustFile >> untrust: anAddedText [
	"Removes the text trust: appended, the last time it is in the file and only as it was appended; every other byte stays."

	| aContents anIndex |
	aContents := self contents.
	anIndex := aContents findLastOccurrenceOfString: anAddedText startingAt: 1.
	anIndex = 0
		ifTrue: [ ^ 'kept: the trust entry the workbench added is not in ' , file fullName
				, ' as it was added' ].
	(GtLAtomicFile on: file)
		write: (aContents first: anIndex - 1)
				, (aContents allButFirst: anIndex - 1 + anAddedText size).
	^ 'trust removed'
]
