"
I am a memory store whose folders at some paths cannot be listed, as a folder of the disk without read permission, or cannot be looked at at all: the examples check that a read of a Claude folder notes such a folder as a problem and lists the others, and that a read that fails leaves an empty list.
"
Class {
	#name : 'GtLUnlistableFolderMemoryStore',
	#superclass : 'MemoryStore',
	#instVars : [
		'unlistablePaths',
		'unreadablePaths'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLUnlistableFolderMemoryStore >> beUnlistable: aPath [
	(unlistablePaths ifNil: [ unlistablePaths := Set new ]) add: aPath
]

{ #category : 'accessing' }
GtLUnlistableFolderMemoryStore >> beUnreadable: aPath [
	(unreadablePaths ifNil: [ unreadablePaths := Set new ]) add: aPath
]

{ #category : 'public' }
GtLUnlistableFolderMemoryStore >> directoryAt: aPath nodesDo: aBlock [
	(unlistablePaths notNil and: [ unlistablePaths includes: aPath ])
		ifTrue: [ ^ FileException signalWith: aPath ].
	^ super directoryAt: aPath nodesDo: aBlock
]

{ #category : 'public' }
GtLUnlistableFolderMemoryStore >> nodeAt: aPath ifPresent: presentBlock ifAbsent: absentBlock [
	(unreadablePaths notNil and: [ unreadablePaths includes: aPath ])
		ifTrue: [ ^ FileException signalWith: aPath ].
	^ super
		nodeAt: aPath
		ifPresent: presentBlock
		ifAbsent: absentBlock
]
