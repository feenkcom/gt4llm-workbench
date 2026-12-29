"
I am the config.toml of a Codex home as the place where an agent folder is marked trusted, so that Codex loads the folder's .codex/config.toml and .codex/hooks.json.

{{gtMethod:GtLCodexTrustFile>>#trust:through:}} appends a table `[projects.""<folder>""]` with `trust_level = ""trusted""` when the file has no table of that folder in any spelling, and answers the exact text it appended, which the agent folder's manifest records. {{gtMethod:GtLCodexTrustFile>>#untrust:through:}} removes that text only if it is still there as appended. A table the user had is never touched, also one that does not trust the folder ({{gtMethod:GtLCodexTrustFile>>#isTrusted:}}), and every other byte of the file stays. The Codex agent kind trusts the folder of a Terminal or detached launch with me ({{gtMethod:GtLCodexAgentKind>>#trust:in:}}).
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
GtLCodexTrustFile >> trust: aPath through: aHost [
	"Appends the trusted table of aPath unless the file has one; answers the text appended, which untrust:through: removes again, or nil when the table was there."

	| aContents anAdded |
	(self hasTableFor: aPath) ifTrue: [ ^ nil ].
	aContents := self contents.
	anAdded := (aContents isEmpty
			ifTrue: [ '' ]
			ifFalse: [ (aContents endsWith: String lf)
					ifTrue: [ String lf ]
					ifFalse: [ String lf , String lf ] ]) , (self blockFor: aPath).
	aHost write: aContents , anAdded to: file.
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
GtLCodexTrustFile >> untrust: anAddedText through: aHost [
	"Removes the text trust:through: appended, the last time it is in the file and only as it was appended; every other byte stays."

	| aContents anIndex |
	aContents := self contents.
	anIndex := aContents findLastOccurrenceOfString: anAddedText startingAt: 1.
	anIndex = 0
		ifTrue: [ ^ 'kept: the trust entry the workbench added is not in ' , file fullName
				, ' as it was added' ].
	aHost
		write: (aContents first: anIndex - 1)
				, (aContents allButFirst: anIndex - 1 + anAddedText size)
		to: file.
	^ 'trust removed'
]
