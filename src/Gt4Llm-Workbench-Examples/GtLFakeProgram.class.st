"
I am a program of the fake operating system of the workbench examples: a long command whose effect I play on the example's file system.

When an operation starts a long command, {{gtClass:GtLFakeWorkbenchProcesses}} gives it to the first program that {{gtMethod:GtLFakeProgram>>#handles:}} it; {{gtMethod:GtLFakeProgram>>#start:exitCodeFile:in:}} then writes what the real program would (files, links, children it starts) and its exit code ({{gtMethod:GtLFakeProgram>>#exit:file:}}). So examples run the real command lines the image sources and steps build, and check what they leave behind. My subclasses: {{gtClass:GtLFakeCopyProgram}} and {{gtClass:GtLFakeDownloadProgram}} (always there), {{gtClass:GtLFakeInstallerProgram}} and {{gtClass:GtLFakeNpmProgram}} (added by an example with {{gtMethod:GtLFakeWorkbenchProcesses>>#addProgram:}}).
"
Class {
	#name : 'GtLFakeProgram',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'running' }
GtLFakeProgram >> exit: aCode file: anExitFile [
	anExitFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: aCode printString ]
]

{ #category : 'running' }
GtLFakeProgram >> fileAt: aPathString like: aFile [
	^ aFile fileSystem referenceTo: aPathString
]

{ #category : 'testing' }
GtLFakeProgram >> handles: aCommand [
	^ self subclassResponsibility
]

{ #category : 'running' }
GtLFakeProgram >> start: aCommand exitCodeFile: anExitFile in: aFakeProcessService [
	^ self subclassResponsibility
]
