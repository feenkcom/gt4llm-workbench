"
I am a memory file store for examples in which some folders cannot be listed or read, as folders of the disk without read permission.

{{gtMethod:GtLUnlistableFolderMemoryStore>>#beUnlistable:}} makes a listing of a path fail, {{gtMethod:GtLUnlistableFolderMemoryStore>>#beUnreadable:}} any look at it; both signal a `FileException` as the disk would. Used by {{gtMethod:GtLWorkbenchContinueConversationExamples>>#oneUnreadableFolderLeavesTheOthersListed}}: a read of a Claude folder notes an unlistable project folder as a problem and lists the others, and a read that fails leaves an empty list with its reason.
"
Class {
	#name : 'GtLUnlistableFolderMemoryStore',
	#superclass : 'MemoryStore',
	#instVars : [
		'unlistablePaths',
		'unreadablePaths'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
