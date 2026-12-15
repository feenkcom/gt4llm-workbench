"
I am the language of the scripts and commands the workbench writes to start an agent: how a word is quoted, the wrapper script that starts the agent (its contents and its extension), the lines a launch adds to it, the agent environment file and how the wrapper reads and deletes it, the prompt argument read from a file, and the hook command that writes a record into the registry. A platform answers me (GtLPlatform>>shell).
"
Class {
	#name : 'GtLShellDialect',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'hooks' }
GtLShellDialect class >> registryVariableName [
	"The variable that names the hook registry for a hook command that is the same in every agent folder (registryHookCommandFromEnvironmentFor:)."

	^ 'GTL_WORKBENCH_REGISTRY'
]

{ #category : 'wrapper' }
GtLShellDialect >> commandToRun: aWrapperFile [
	"The command that runs a wrapper script without a terminal."

	^ self subclassResponsibility
]

{ #category : 'environment file' }
GtLShellDialect >> environmentFileContentsOf: aDictionary [
	"The agent environment file: one assignment per variable."

	^ self subclassResponsibility
]

{ #category : 'wrapper' }
GtLShellDialect >> exitLineIfExists: aMarkerFile removing: aPidFile [
	"The line that ends a wrapper whose launch was given up (aMarkerFile exists), removing its pid file."

	^ self subclassResponsibility
]

{ #category : 'wrapper' }
GtLShellDialect >> exportLine: aName value: aValue [
	^ self subclassResponsibility
]

{ #category : 'command lines' }
GtLShellDialect >> handRunLineOf: aCommandLine in: aFolderPathOrNil removing: theRemovedNames requiring: theNames [
	"A line a user runs by hand: into aFolderPathOrNil, without theRemovedNames, and with each of theNames from the user's own environment; a name that is not set there stops the line and is named, so that the line never runs with it missing."

	^ self subclassResponsibility
]

{ #category : 'wrapper' }
GtLShellDialect >> pidLine: aPidFile [
	"The line that writes the wrapper's own pid, which the agent keeps, into aPidFile."

	^ self subclassResponsibility
]

{ #category : 'command lines' }
GtLShellDialect >> promptArgumentAfterOptionsFrom: aFile [
	"The prompt argument after an end of the options, for a command whose parser would read a prompt beginning with - as its options, or a first word as its subcommand."

	^ (self quoted: '--') , ' ' , (self promptArgumentFrom: aFile)
]

{ #category : 'command lines' }
GtLShellDialect >> promptArgumentFrom: aFile [
	"An argument whose value is the contents of aFile."

	^ self subclassResponsibility
]

{ #category : 'quoting' }
GtLShellDialect >> quoted: aString [
	"aString as one word of a command line."

	^ self subclassResponsibility
]

{ #category : 'environment file' }
GtLShellDialect >> readAndDeleteLinesOf: aFile [
	"The wrapper's lines that read the environment file, delete it, and stop when it is missing."

	^ self subclassResponsibility
]

{ #category : 'hooks' }
GtLShellDialect >> registryHookCommandFor: anEventName registry: aRegistryPath [
	"The command of the workbench's hook for anEventName: it writes the hook's input as a record file into the registry folder, named as GtLImageContract class>>hookRecordFormat says, under the launch id of GTL_WORKBENCH_LAUNCH_ID."

	^ self subclassResponsibility
]

{ #category : 'hooks' }
GtLShellDialect >> registryHookCommandFromEnvironmentFor: anEventName [
	"Like registryHookCommandFor:registry:, with the registry of the variable registryVariableName and the launch id of GTL_WORKBENCH_LAUNCH_ID, so that the command text is the same in every agent folder and every workbench; without the registry variable (the agent runs outside the workbench) it reads its input and writes nothing."

	^ self subclassResponsibility
]

{ #category : 'wrapper' }
GtLShellDialect >> wrapperContentsOf: aWrapperScript [
	"The script that changes to the agent folder, removes the variables the agent must not inherit, reads and deletes the environment file, runs the wrapper's lines and replaces itself with the agent's command line."

	^ self subclassResponsibility
]

{ #category : 'wrapper' }
GtLShellDialect >> wrapperExtension [
	"The extension of a wrapper script file, with its dot."

	^ self subclassResponsibility
]
