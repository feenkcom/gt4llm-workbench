"
I am a program of the fake operating system of GtLFakeProcessRunner: a long command whose effect on files and processes I simulate (what the real program writes, which children it starts, its exit code), so examples route through the strategies' real command lines.
"
Class {
	#name : 'GtLFakeProgram',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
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
GtLFakeProgram >> start: aCommand exitCodeFile: anExitFile in: aFakeRunner [
	^ self subclassResponsibility
]
