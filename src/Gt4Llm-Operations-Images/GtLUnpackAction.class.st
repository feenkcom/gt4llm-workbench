"
I am the step that unpacks an archive into a new folder, under the marker rule.

The files service's unpack command ({{gtMethod:GtLFileService>>#unpackCommandOf:into:}}) runs as a long command of my step: a command that runs apart from the image and writes its exit code into an exit file beside the folder. The marker rule ({{gtClass:GtLMarkedFolderAction}}) makes a cut unpack safe to clean up and do again, and my undo deletes only what I unpacked. A client's subclass may find its archive, folder and exit file otherwise (archiveIn:, folderIn:, exitFileIn:).
"
Class {
	#name : 'GtLUnpackAction',
	#superclass : 'GtLMarkedFolderAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'instance creation' }
GtLUnpackAction class >> archive: anArchive folder: aFolder [
	^ self with: {#archive -> anArchive. #folder -> aFolder} asDictionary
]

{ #category : 'accessing' }
GtLUnpackAction class >> hostIntent [
	^ #unpackArchive
]

{ #category : 'declaring' }
GtLUnpackAction class >> jsonType [
	^ 'installation.unpack'
]

{ #category : 'declaring' }
GtLUnpackAction class >> parameters [
	^ {GtLActionParameter named: #archive kind: #location.
		GtLActionParameter named: #folder kind: #location}
]

{ #category : 'accessing' }
GtLUnpackAction class >> unpackTimeout [
	^ 10 minutes
]

{ #category : 'running' }
GtLUnpackAction >> archiveIn: aContext [
	^ aContext fileAt: (self at: #archive)
]

{ #category : 'accessing' }
GtLUnpackAction >> busyText [
	^ 'being unpacked'
]

{ #category : 'accessing' }
GtLUnpackAction >> doneText [
	^ 'unpacked from this archive'
]

{ #category : 'running' }
GtLUnpackAction >> fill: aFolder in: aContext [
	aContext
		runLongOrFail: (aContext host files
				unpackCommandOf: (self archiveIn: aContext)
				into: aFolder)
		exitCodeFile: (self exitFileIn: aContext)
		timeout: self class unpackTimeout
		failure: 'unpacking failed'
]

{ #category : 'accessing' }
GtLUnpackAction >> folderLocation [
	^ self at: #folder
]

{ #category : 'accessing' }
GtLUnpackAction >> intent [
	^ 'unpacks the archive into the folder, under a marker of its own'
]

{ #category : 'accessing' }
GtLUnpackAction >> label [
	^ 'Unpack ' , (self at: #archive) basename , ' into ' , (self at: #folder) printString
]

{ #category : 'accessing' }
GtLUnpackAction >> runText [
	^ 'an unpack of this archive'
]
