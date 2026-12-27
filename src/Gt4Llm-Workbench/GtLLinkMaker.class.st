"
I make the links of a copy of an installation: a symbolic link for a linked entry, and a tree of real folders with a link per file for an entry linked file by file.

The copy image source asks me for the entries its copy plan links ({{gtMethod:GtLCopyInstallationImageSource>>#link:for:step:}}). A link always points at the real target, never at another link, so it does not dangle when another work session that held a link goes ({{gtMethod:GtLLinkMaker>>#link:to:for:}}). The host makes each link (its files service's link command, run by its processes service), and a link that cannot be made fails the step with the command's error.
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
	aWorkSession environment host ensureFolder: aLink parent.
	aTarget := aWorkSession environment host files realPathOf: aSource.
	aResult := aWorkSession environment host processes
			runShort: (aWorkSession environment host files linkCommandOf: aLink to: aTarget).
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
	aWorkSession environment host ensureFolder: aTarget.
	^ aSource children
		inject: 0
		into: [ :aSum :each | 
			aSum
				+ (self
						linkTree: each
						at: aTarget / each basename
						for: aWorkSession) ]
]
