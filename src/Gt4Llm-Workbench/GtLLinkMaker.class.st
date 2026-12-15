"
I make the links of a copy plan through the process runner: a symbolic link per linked entry, and a tree of folders with a link per file for entries linked file by file. Windows needs junctions and hard links instead.
"
Class {
	#name : 'GtLLinkMaker',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'linking' }
GtLLinkMaker >> link: aLink to: aSource for: aWorkSession [
	"A link points at the real target, never at a link: a link into another session's link would dangle when that session goes."

	| aTarget aResult |
	aLink parent ensureCreateDirectory.
	aTarget := aWorkSession environment processRunner realPathOf: aSource.
	aResult := aWorkSession environment processRunner
			runShort: (GtLCommand
					executable: '/bin/ln'
					arguments: {'-s'.
							aTarget fullName.
							aLink fullName}).
	aResult isSuccess
		ifFalse: [ self
				error: 'could not link ' , aLink fullName , ' to ' , aTarget fullName , ': '
						, aResult errorOutput ]
]

{ #category : 'linking' }
GtLLinkMaker >> linkEntry: anEntry into: aTargetDirectory for: aWorkSession [
	self
		link: (anEntry targetIn: aTargetDirectory)
		to: anEntry source
		for: aWorkSession.
	^ 1
]

{ #category : 'linking' }
GtLLinkMaker >> linkFilesOf: anEntry into: aTargetDirectory for: aWorkSession [
	"A tree of real folders with a link per file: for executables that resolve paths from where they are."

	^ self
		linkTree: anEntry source
		at: (anEntry targetIn: aTargetDirectory)
		for: aWorkSession
]

{ #category : 'linking' }
GtLLinkMaker >> linkTree: aSource at: aTarget for: aWorkSession [
	aSource isDirectory
		ifFalse: [ self
				link: aTarget
				to: aSource
				for: aWorkSession.
			^ 1 ].
	aTarget ensureCreateDirectory.
	^ aSource children
		inject: 0
		into: [ :aSum :each | 
			aSum
				+ (self
						linkTree: each
						at: aTarget / each basename
						for: aWorkSession) ]
]
