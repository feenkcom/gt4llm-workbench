"
I play npm install --prefix <dir> <package>@<version> for the fake runner: I write the package's package.json and its bin script under <dir>/node_modules, as npm does, or fail with exit code 1 (behavior: #fails).
"
Class {
	#name : 'GtLFakeNpmProgram',
	#superclass : 'GtLFakeProgram',
	#instVars : [
		'behavior'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLFakeNpmProgram >> behavior: aSymbol [
	"#installs (default) or #fails"

	behavior := aSymbol
]

{ #category : 'running' }
GtLFakeNpmProgram >> handles: aCommand [
	^ aCommand executable = 'npm' and: [ aCommand arguments includes: 'install' ]
]

{ #category : 'running' }
GtLFakeNpmProgram >> install: aPackageSpecifier in: aPrefixDirectory [
	| aName aPackageDirectory aBinDirectory |
	aName := aPackageSpecifier copyUpToLast: $@.
	aPackageDirectory := (aPrefixDirectory / 'node_modules' resolveString: aName)
			ensureCreateDirectory.
	aPackageDirectory / 'package.json'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (STONJSON
						toString: (Dictionary new
								at: 'name' put: aName;
								at: 'version' put: (aPackageSpecifier copyAfterLast: $@);
								yourself)) ].
	aBinDirectory := (aPrefixDirectory / 'node_modules' / '.bin')
			ensureCreateDirectory.
	aBinDirectory / (aName copyAfterLast: $/)
		writeStreamDo: [ :aStream | aStream nextPutAll: '#!/usr/bin/env node' ]
]

{ #category : 'running' }
GtLFakeNpmProgram >> start: aCommand exitCodeFile: anExitFile in: aFakeRunner [
	| aProcess |
	aProcess := aFakeRunner newProcess: #long command: aCommand.
	behavior = #fails
		ifTrue: [ self exit: 1 file: anExitFile ]
		ifFalse: [ self
				install: aCommand arguments last
				in: (self fileAt: (aCommand arguments after: '--prefix') like: anExitFile).
			self exit: 0 file: anExitFile ].
	aFakeRunner endProcess: aProcess.
	^ aProcess identity
]
