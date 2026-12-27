"
I am a file that another image moves away at one chosen moment, for the examples of writers that must survive a rotation.

At the Nth call of size, before it answers, or of exists, after it answered, I rename the file to its name with .moved added ({{gtMethod:GtLExampleVanishingFile>>#movedFile}}), as a rotation in another image sets a journal aside; {{gtMethod:GtLExampleVanishingFile class>>#on:movedAwayAtCall:of:}} chooses the call. So an example shows, deterministically, that a write to a file moved between its check and its open still reaches a file ({{gtMethod:GtLAtomicFileExamples>>#anAppendCreatesAFileMovedAwayBeforeItsOpen}}).

The journal examples of Gt4Llm-Operations-Examples use me too.
"
Class {
	#name : 'GtLExampleVanishingFile',
	#superclass : 'FileReference',
	#instVars : [
		'selector',
		'callNumber',
		'calls'
	],
	#category : 'Gt4Llm-Host-Examples-Support',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleVanishingFile class >> on: aFile movedAwayAtCall: anInteger of: aSelector [
	^ (self fileSystem: aFile fileSystem path: aFile path)
		setSelector: aSelector callNumber: anInteger;
		yourself
]

{ #category : 'testing' }
GtLExampleVanishingFile >> exists [
	| anAnswer |
	anAnswer := super exists.
	self noteCallOf: #exists.
	^ anAnswer
]

{ #category : 'accessing' }
GtLExampleVanishingFile >> movedFile [
	^ (self fileSystem referenceTo: self path) parent / (self basename , '.moved')
]

{ #category : 'private' }
GtLExampleVanishingFile >> noteCallOf: aSelector [
	aSelector = selector ifFalse: [ ^ self ].
	calls := calls + 1.
	calls = callNumber
		ifTrue: [ (self fileSystem referenceTo: self path) renameTo: self movedFile basename ]
]

{ #category : 'initialization' }
GtLExampleVanishingFile >> setSelector: aSelector callNumber: anInteger [
	selector := aSelector.
	callNumber := anInteger.
	calls := 0
]

{ #category : 'accessing' }
GtLExampleVanishingFile >> size [
	self noteCallOf: #size.
	^ super size
]
