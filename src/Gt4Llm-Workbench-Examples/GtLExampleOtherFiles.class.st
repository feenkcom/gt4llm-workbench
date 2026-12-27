"
I am the files service of {{gtClass:GtLExampleOtherHost}}, the client-shaped second host of the examples.

I run POSIX commands, but write native paths as a Windows system writes them (`C:` and backslashes).

I am a {{gtClass:GtLPosixFiles}} with only {{gtMethod:GtLExampleOtherFiles>>#nativePathOf:}} changed, so an example sees that a script or a command gets the host's native path, never a file reference's full name. {{gtMethod:GtLFakeWorkbenchProcesses>>#fileAtNativePath:in:}} reads such paths back.
"
Class {
	#name : 'GtLExampleOtherFiles',
	#superclass : 'GtLPosixFiles',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'paths' }
GtLExampleOtherFiles >> nativePathOf: aFile [
	^ 'C:' , (aFile fullName copyReplaceAll: '/' with: '\')
]
