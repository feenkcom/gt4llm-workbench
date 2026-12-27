"
I am the language of the scripts and command lines a host writes to run a command or to start an agent.

I render:
- a command as one line ({{gtMethod:GtLShellDialect>>#commandLineOf:}}), or as a line that starts it detached and prints its pid ({{gtMethod:GtLShellDialect>>#detachedLineOf:}}); a word quoted as one ({{gtMethod:GtLShellDialect>>#quoted:}}) and the prefix that sets and removes variables
- the login script a terminal runs, and the wrapper script that starts an agent in its folder, reads and deletes its environment file, and replaces itself with the agent's command ({{gtMethod:GtLShellDialect>>#wrapperContentsIn:unsetting:environmentFile:lines:commandLine:}})
- a prompt argument whose value is read from a file
- the hook command that writes a hook's input as a record file into a registry folder ({{gtMethod:GtLShellDialect>>#registryHookCommandFor:registry:}})
- a line a user runs by hand, which stops and names a variable it needs that is not set ({{gtMethod:GtLShellDialect>>#handRunLineOf:in:removing:requiring:}})

A host answers its dialect ({{gtMethod:GtLHost>>#shell}}). {{gtClass:GtLPosixShell}} is the one built; an unbuilt system refuses to give one.
"
Class {
	#name : 'GtLShellDialect',
	#superclass : 'GtLHostService',
	#category : 'Gt4Llm-Host-Shell',
	#package : 'Gt4Llm-Host',
	#tag : 'Shell'
}

{ #category : 'hooks' }
GtLShellDialect class >> registryVariableName [
	"The variable that names the hook registry for a hook command that is the same in every agent folder (registryHookCommandFromEnvironmentFor:)."

	^ 'GTL_WORKBENCH_REGISTRY'
]

{ #category : 'commands' }
GtLShellDialect >> commandLineOf: aCommand [
	"aCommand (GtLCommand) as one line of this shell."

	^ self subclassResponsibility
]

{ #category : 'wrapper' }
GtLShellDialect >> commandToRun: aWrapperFile [
	"The command that runs a wrapper script without a terminal."

	^ self subclassResponsibility
]

{ #category : 'commands' }
GtLShellDialect >> detachedLineOf: aCommand [
	"The line that starts aCommand as a process that outlives its parent and prints its pid."

	^ self subclassResponsibility
]

{ #category : 'commands' }
GtLShellDialect >> envPrefixOf: theEntries removing: theNames [
	"What goes before a command line so that it runs with theEntries (name -> value) set and theNames removed; empty when there are none."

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

{ #category : 'scripts' }
GtLShellDialect >> loginScriptSaying: aMessage running: aCommandLine [
	"A script a terminal runs for a login: it shows aMessage, then becomes aCommandLine."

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
	"The command of the workbench's hook for anEventName: it writes the hook's input as a record file into the registry folder, named <launch id>.<event>.<seconds>-<pid>.json, under the launch id of GTL_WORKBENCH_LAUNCH_ID."

	^ self subclassResponsibility
]

{ #category : 'hooks' }
GtLShellDialect >> registryHookCommandFromEnvironmentFor: anEventName [
	"Like registryHookCommandFor:registry:, with the registry of the variable registryVariableName and the launch id of GTL_WORKBENCH_LAUNCH_ID, so that the command text is the same in every agent folder and every workbench; without the registry variable (the agent runs outside the workbench) it reads its input and writes nothing."

	^ self subclassResponsibility
]

{ #category : 'wrapper' }
GtLShellDialect >> wrapperContentsIn: aFolder unsetting: theNames environmentFile: anEnvironmentFile lines: theLines commandLine: aCommandLine [
	"The script that changes to aFolder, removes theNames, reads and deletes anEnvironmentFile, runs theLines and replaces itself with aCommandLine."

	^ self subclassResponsibility
]

{ #category : 'wrapper' }
GtLShellDialect >> wrapperExtension [
	"The extension of a wrapper script file, with its dot."

	^ self subclassResponsibility
]
