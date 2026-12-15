"
I am one command line: executable, arguments, working directory, variables to set and to remove, log file. I print myself as the shell line a detached spawn runs.
"
Class {
	#name : 'GtLCommand',
	#superclass : 'Object',
	#instVars : [
		'executable',
		'arguments',
		'workingDirectory',
		'environment',
		'removedVariables',
		'logFile'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'shell' }
GtLCommand class >> closeInheritedDescriptorsString [
	"The manager's descriptors are not close-on-exec, so a detached process would inherit its sockets and files (B16). The subshell closes every descriptor above 2 before it execs: the pid stays the subshell's."

	^ 'for aFd in /dev/fd/*; do aNumber=${aFd##*/}; [ "$aNumber" -gt 2 ] 2>/dev/null && eval "exec $aNumber>&-"; done; '
]

{ #category : 'instance creation' }
GtLCommand class >> executable: aString arguments: aCollection [
	^ self new
		executable: aString;
		arguments: aCollection;
		yourself
]

{ #category : 'agent harness' }
GtLCommand class >> harnessVariablePrefixes [
	^ #('CLAUDE_CODE_' 'CLAUDE_AGENT_SDK')
]

{ #category : 'accessing' }
GtLCommand class >> harnessVariables [
	^ self harnessVariablesIn: Smalltalk os environment asDictionary
]

{ #category : 'environment' }
GtLCommand class >> harnessVariablesIn: anEnvironmentDictionary [
	"Variables of the agent harness that runs this image: a launched agent must not inherit them."

	| theNames |
	theNames := Set
			withAll: #('CLAUDECODE' 'CLAUDE_CODE_SESSION_ID' 'CLAUDE_CODE_CHILD_SESSION' 'CLAUDE_CODE_ENTRYPOINT' 'CLAUDE_AGENT_SDK_VERSION').
	anEnvironmentDictionary
		keysDo: [ :each | 
			(self harnessVariablePrefixes
				anySatisfy: [ :aPrefix | each beginsWith: aPrefix ])
				ifTrue: [ theNames add: each ] ].
	^ theNames asSortedCollection asArray
]

{ #category : 'accessing' }
GtLCommand class >> shell [
	"The shell the process runner runs every command through (/bin/sh), so the dialect that quotes my command string."

	^ GtLPosixShell new
]

{ #category : 'accessing' }
GtLCommand class >> shellQuoted: aString [
	"POSIX quoting, for the commands of the POSIX process runner; what an agent's launch writes is quoted by its platform's shell (GtLShellDialect>>quoted:)."

	^ self shell quoted: aString
]

{ #category : 'accessing' }
GtLCommand >> arguments [
	^ arguments ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLCommand >> arguments: aCollection [
	arguments := aCollection asArray
]

{ #category : 'printing' }
GtLCommand >> commandString [
	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: (self class shellQuoted: executable).
			self arguments
				do: [ :each | 
					aStream
						space;
						nextPutAll: (self class shellQuoted: each) ] ]
]

{ #category : 'printing' }
GtLCommand >> detachedShellString [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '( ';
				nextPutAll: self class closeInheritedDescriptorsString.
			workingDirectory
				ifNotNil: [ aStream
						nextPutAll: 'cd ';
						nextPutAll: (self class shellQuoted: workingDirectory fullName);
						nextPutAll: ' && ' ].
			aStream nextPutAll: 'exec /usr/bin/env'.
			self removedVariables
				do: [ :each | 
					aStream
						nextPutAll: ' -u ';
						nextPutAll: each ].
			self environment
				keysAndValuesDo: [ :aKey :aValue | 
					aStream
						space;
						nextPutAll: (self class shellQuoted: aKey , '=' , aValue) ].
			aStream
				space;
				nextPutAll: self commandString.
			aStream
				nextPutAll: ' > ';
				nextPutAll: (self class
						shellQuoted: (logFile ifNil: [ '/dev/null' ] ifNotNil: [ :aFile | aFile fullName ])).
			aStream nextPutAll: ' 2>&1 < /dev/null ) > /dev/null 2>&1 & echo $!' ]
]

{ #category : 'accessing' }
GtLCommand >> environment [
	^ environment ifNil: [ environment := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLCommand >> environment: aDictionary [
	environment := aDictionary
]

{ #category : 'accessing' }
GtLCommand >> executable [
	^ executable
]

{ #category : 'accessing' }
GtLCommand >> executable: aString [
	executable := aString
]

{ #category : 'accessing' }
GtLCommand >> logFile [
	^ logFile
]

{ #category : 'accessing' }
GtLCommand >> logFile: aFile [
	logFile := aFile
]

{ #category : 'printing' }
GtLCommand >> printOn: aStream [
	aStream nextPutAll: self commandString
]

{ #category : 'accessing' }
GtLCommand >> removedVariables [
	^ removedVariables ifNil: [ self class harnessVariables ]
]

{ #category : 'accessing' }
GtLCommand >> removedVariables: aCollection [
	removedVariables := aCollection
]

{ #category : 'accessing' }
GtLCommand >> workingDirectory [
	^ workingDirectory
]

{ #category : 'accessing' }
GtLCommand >> workingDirectory: aDirectory [
	workingDirectory := aDirectory
]
