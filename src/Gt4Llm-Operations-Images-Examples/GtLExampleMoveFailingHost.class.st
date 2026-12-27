"
I am a fake host whose system refuses every rename, as it refuses a rename of a folder to another volume.

The rename fails as a primitive failure of the file system does on a real disk. {{gtMethod:GtLInstallReleaseRepairExamples>>#aMoveToTheTrashThatDidNotHappenFails}} uses me to show that a move to the trash never copies and leaves the folder where it was.
"
Class {
	#name : 'GtLExampleMoveFailingHost',
	#superclass : 'GtLFakeHost',
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'locations' }
GtLExampleMoveFailingHost >> rename: aLocation to: anotherLocation [
	^ self
		change: #rename
		with: {aLocation printString.
				anotherLocation printString}
		do: [ self primitiveFailed: #rename:ifAbsent:to:ifPresent:fileSystem: ]
]
