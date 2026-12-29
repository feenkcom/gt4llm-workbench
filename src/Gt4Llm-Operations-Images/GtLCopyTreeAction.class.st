"
I am the step that copies a folder to a new folder, under the marker rule.

I copy my entries, relative paths of the source, or else every entry of the source, with the files service's clone command ({{gtMethod:GtLFileService>>#cloneCommandOfEntries:into:}}): a copy-on-write clone where the volume can, a plain copy otherwise. I run one command per folder that receives entries, so an entry deeper in the source lands at its relative path, and while a command runs my step shows the bytes copied so far against those of the source's entries. The source is only read, and its marker is never copied: the copy holds its own ({{gtClass:GtLFolderMarker}}).

My check is impossible for a missing source, and for a source whose marker is not complete (an interrupted unpack or copy), since a copy of it would not be whole; the rest is the marker rule ({{gtClass:GtLMarkedFolderAction}}). A client's subclass may find its source, entries, folder, exit file and timeout otherwise (sourceIn:, entryPathsIn:, folderIn:, exitFileIn:, copyTimeoutIn:).
"
Class {
	#name : 'GtLCopyTreeAction',
	#superclass : 'GtLMarkedFolderAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'accessing' }
GtLCopyTreeAction class >> copyTimeout [
	^ 30 minutes
]

{ #category : 'accessing' }
GtLCopyTreeAction class >> hostIntent [
	^ #cloneTree
]

{ #category : 'declaring' }
GtLCopyTreeAction class >> jsonType [
	^ 'installation.copyTree'
]

{ #category : 'declaring' }
GtLCopyTreeAction class >> parameters [
	"entries: the relative paths (with slashes) of the source's entries to copy, or nil for every entry but the source's marker."

	^ {GtLActionParameter named: #source kind: #location.
		GtLActionParameter named: #target kind: #location.
		GtLActionParameter named: #entries kind: #json}
]

{ #category : 'instance creation' }
GtLCopyTreeAction class >> source: aLocation target: anotherLocation [
	^ self with: {#source -> aLocation. #target -> anotherLocation} asDictionary
]

{ #category : 'instance creation' }
GtLCopyTreeAction class >> source: aLocation target: anotherLocation entries: thePathsOrOutputReference [
	^ self
		with: {#source -> aLocation.
				#target -> anotherLocation.
				#entries -> thePathsOrOutputReference} asDictionary
]

{ #category : 'accessing' }
GtLCopyTreeAction >> busyText [
	^ 'being copied'
]

{ #category : 'running' }
GtLCopyTreeAction >> bytesOf: theRelativePaths in: aFolder on: aHost [
	^ theRelativePaths
		inject: 0
		into: [ :aSum :each | aSum + (aHost bytesIn: (aFolder resolveString: each)) ]
]

{ #category : 'running' }
GtLCopyTreeAction >> checkSourceIn: aContext [
	"A missing source is impossible, and so is a source that an action of the marker rule has not finished (its marker is not complete): a copy of it would not be whole."

	| aSource aMarker |
	aSource := self sourceIn: aContext.
	(aContext host exists: aSource)
		ifFalse: [ ^ GtLCheckResult impossible: self sourceName , ' does not exist' ].
	aMarker := GtLFolderMarker in: aSource on: aContext host.
	(aMarker notNil and: [ aMarker isComplete not ])
		ifTrue: [ ^ GtLCheckResult
				impossible: self sourceName , ' was not finished by ' , aMarker operationId asString
						, ': a copy of it would not be whole' ].
	^ nil
]

{ #category : 'running' }
GtLCopyTreeAction >> copyTimeoutIn: aContext [
	^ self class copyTimeout
]

{ #category : 'accessing' }
GtLCopyTreeAction >> doneText [
	^ 'copied from this source'
]

{ #category : 'running' }
GtLCopyTreeAction >> entryPathsIn: aContext [
	"The relative paths of the entries I copy: my entries, else every entry of the source."

	^ (self valueOf: #entries in: aContext)
		ifNil: [ aContext host childNamesOf: (self sourceIn: aContext) ]
]

{ #category : 'running' }
GtLCopyTreeAction >> fill: aFolder in: aContext [
	"One clone command per folder that receives entries, so an entry deeper in the source lands at its relative path. The source's marker is never copied: the copy holds its own. A cancel before a command spawns none, and one while it runs TERMs it. While a command runs, my step shows the bytes copied so far against the bytes of all my entries in the source (progressOf:in:after:of:in:)."

	| aSource theGroups theParents theSourceBytes aTotal aCopied |
	aSource := self sourceIn: aContext.
	theGroups := ((self entryPathsIn: aContext)
			reject: [ :each | each = GtLFolderMarker fileName ])
			groupedBy: [ :each | (each includes: $/) ifTrue: [ each copyUpToLast: $/ ] ifFalse: [ '' ] ].
	theParents := theGroups keys asSortedCollection asArray.
	theSourceBytes := theParents
			collect: [ :aParent | 
				self
					bytesOf: (theGroups at: aParent)
					in: aSource
					on: aContext host ].
	aTotal := theSourceBytes inject: 0 into: [ :aSum :each | aSum + each ].
	aCopied := 0.
	theParents
		withIndexDo: [ :aParent :anIndex | 
			| aTarget theEntries |
			theEntries := theGroups at: aParent.
			aTarget := aParent isEmpty
					ifTrue: [ aFolder ]
					ifFalse: [ aFolder resolveString: aParent ].
			aContext checkCancel.
			aContext host ensureFolder: aTarget.
			aContext
				runLongOrFail: (aContext host files
						cloneCommandOfEntries: (theEntries collect: [ :each | aSource resolveString: each ])
						into: aTarget)
				exitCodeFile: (self exitFileIn: aContext)
				timeout: (self copyTimeoutIn: aContext)
				progress: (self
						progressOf: theEntries
						in: aFolder
						after: aCopied
						of: aTotal
						in: aContext)
				failure: 'the copy failed'.
			aCopied := aCopied + (theSourceBytes at: anIndex).
			aContext
				progress: aCopied
				of: aTotal
				unit: #bytes ]
]

{ #category : 'accessing' }
GtLCopyTreeAction >> folderLocation [
	^ self at: #target
]

{ #category : 'accessing' }
GtLCopyTreeAction >> intent [
	^ 'copies the folder to a new folder; the source is only read'
]

{ #category : 'accessing' }
GtLCopyTreeAction >> label [
	^ 'Copy ' , self sourceName , ' to ' , (self at: #target) printString
]

{ #category : 'running' }
GtLCopyTreeAction >> progressOf: theEntries in: aFolder after: aCopied of: aTotal in: aContext [
	"The progress of one clone command, evaluated at each poll: aCopied bytes of the commands before it, and the bytes its entries hold in aFolder so far, against aTotal, so a plain copy of a large file shows how far it got; aFolder is read again only after nine times as long as its last read took."

	| aNextRead |
	aNextRead := 0.
	^ [ Time millisecondClockValue >= aNextRead
		ifTrue: [ | aStart |
			aStart := Time millisecondClockValue.
			aContext
				progress: aCopied
						+ (self
								bytesOf: theEntries
								in: aFolder
								on: aContext host)
				of: aTotal
				unit: #bytes.
			aNextRead := Time millisecondClockValue
					+ ((Time millisecondClockValue - aStart) * 9) ] ]
]

{ #category : 'accessing' }
GtLCopyTreeAction >> runText [
	^ 'a copy of this source'
]

{ #category : 'running' }
GtLCopyTreeAction >> sourceIn: aContext [
	"The folder I copy from, as my step resolves it."

	^ aContext fileAt: (self at: #source)
]

{ #category : 'accessing' }
GtLCopyTreeAction >> sourceName [
	"The source as my checks name it."

	^ (self at: #source) printString
]
