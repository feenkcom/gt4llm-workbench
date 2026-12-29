"
I am a disk store that lets another writer act at one chosen moment of a system call, for the examples of two writers on one file: once in the next append, after its file is open and before it writes ({{gtMethod:GtLExampleInterruptedDiskStore>>#whenAppendOpened:}}), and once right before the next rename or link, after the checks that come before it ({{gtMethod:GtLExampleInterruptedDiskStore>>#beforeRenameOrLink:}}). So an example shows deterministically what a preempted or frozen writer meets ({{gtMethod:GtLOperationJournalExamples>>#aLineAppendedWhileAnotherWriterRotatesIsKept}}, {{gtMethod:GtLAtomicFileExamples>>#aLockPutBackNeverReplacesALockCreatedMeanwhile}}).

An example makes me and a file system on me (FileSystem store:); I am never the store of the image's disk ({{gtMethod:GtLExampleInterruptedDiskStore class>>#isActiveClass}}).
"
Class {
	#name : 'GtLExampleInterruptedDiskStore',
	#superclass : 'UnixStore',
	#instVars : [
		'whenAppendOpened',
		'beforeRenameOrLink'
	],
	#category : 'Gt4Llm-Host-Examples-Support',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Support'
}

{ #category : 'testing' }
GtLExampleInterruptedDiskStore class >> isActiveClass [
	"Never the store of the image's disk file system: only an example makes me."

	^ false
]

{ #category : 'accessing' }
GtLExampleInterruptedDiskStore >> beforeRenameOrLink: aBlock [
	"aBlock runs once, right before the next rename(2) or link(2), after every check that comes before it."

	beforeRenameOrLink := aBlock
]

{ #category : 'private' }
GtLExampleInterruptedDiskStore >> gtlLink: anExistingPath to: aNewPath [
	self interruptBeforeRenameOrLink.
	^ super gtlLink: anExistingPath to: aNewPath
]

{ #category : 'appending' }
GtLExampleInterruptedDiskStore >> gtlOpenToAppend: aFile [
	| aDescriptor aBlock |
	aDescriptor := super gtlOpenToAppend: aFile.
	aBlock := whenAppendOpened.
	whenAppendOpened := nil.
	aBlock ifNotNil: [ aBlock value ].
	^ aDescriptor
]

{ #category : 'private' }
GtLExampleInterruptedDiskStore >> interruptBeforeRenameOrLink [
	| aBlock |
	aBlock := beforeRenameOrLink.
	beforeRenameOrLink := nil.
	aBlock ifNotNil: [ aBlock value ]
]

{ #category : 'private' }
GtLExampleInterruptedDiskStore >> rename: sourcePath to: destinationPath [
	self interruptBeforeRenameOrLink.
	^ super rename: sourcePath to: destinationPath
]

{ #category : 'accessing' }
GtLExampleInterruptedDiskStore >> whenAppendOpened: aBlock [
	"aBlock runs once, in the next append, after its file is open and before it writes."

	whenAppendOpened := aBlock
]
