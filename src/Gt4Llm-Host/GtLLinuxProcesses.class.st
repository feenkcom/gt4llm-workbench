"
I am the processes service of Linux: I read the processes from /proc instead of ps and lsof.

Start times, parents and process groups come from `/proc/<pid>/stat` (a start time is its field 22, the clock ticks since boot, exact where ps has a resolution of one second), argument lines from cmdline, the program from the exe link, open files from the fd links, the working directory from the cwd link and resident memory from status. Signals, commands and spawns are those of my superclass {{gtClass:GtLPosixProcesses}}.

{{gtMethod:GtLLinuxProcesses>>#procDirectory:}} points me at another /proc, so examples run me on a /proc in a memory file system, where a link is a file that holds its target.
"
Class {
	#name : 'GtLLinuxProcesses',
	#superclass : 'GtLPosixProcesses',
	#instVars : [
		'procDirectory'
	],
	#category : 'Gt4Llm-Host-Processes',
	#package : 'Gt4Llm-Host',
	#tag : 'Processes'
}

{ #category : 'querying' }
GtLLinuxProcesses >> executablePathOf: aPid [
	"/proc/<pid>/exe links to the program (comm is cut at 15 characters)."

	aPid isInteger ifFalse: [ ^ nil ].
	^ self linkTargetOf: self procDirectory / aPid printString / 'exe'
]

{ #category : 'proc' }
GtLLinuxProcesses >> fieldsOfStat: aString [
	"The fields after the command name, which is in parentheses and may hold spaces: the first is field 3 (the state)."

	^ (aString copyFrom: (aString lastIndexOf: $)) + 1 to: aString size) substrings
]

{ #category : 'processes' }
GtLLinuxProcesses >> identityOf: aPid [
	aPid isInteger ifFalse: [ ^ nil ].
	^ (self statFieldsOf: aPid)
		ifNotNil: [ :theFields | GtLProcessIdentity pid: aPid startTime: (theFields at: 20) ]
]

{ #category : 'proc' }
GtLLinuxProcesses >> linkTargetOf: aFile [
	| aStore |
	aStore := aFile fileSystem store.
	^ [ (aStore respondsTo: #gtlLinkTargetOf:)
		ifTrue: [ aStore gtlLinkTargetOf: aFile path ]
		ifFalse: [ aFile contents trimBoth ] ] on: Error do: [ nil ]
]

{ #category : 'proc' }
GtLLinuxProcesses >> pidDirectories [
	^ [ self procDirectory directories
		select: [ :each | each basename isAllDigits ] ] on: Error do: [ #() ]
]

{ #category : 'querying' }
GtLLinuxProcesses >> pidsHolding: theFiles [
	"The processes with a descriptor (/proc/<pid>/fd/<n>) that links to one of theFiles."

	| thePaths |
	thePaths := (theFiles select: [ :each | each exists ])
			collect: [ :each | (self realPathOf: each) fullName ].
	thePaths ifEmpty: [ ^ #() ].
	^ (self pidDirectories
		select: [ :aDirectory | 
			([ (aDirectory / 'fd') children ] on: Error do: [ #() ])
				anySatisfy: [ :each | thePaths includes: (self linkTargetOf: each) ] ])
		collect: [ :each | each basename asNumber ]
]

{ #category : 'proc' }
GtLLinuxProcesses >> procDirectory [
	^ procDirectory ifNil: [ procDirectory := FileSystem disk root / 'proc' ]
]

{ #category : 'proc' }
GtLLinuxProcesses >> procDirectory: aDirectory [
	procDirectory := aDirectory
]

{ #category : 'querying' }
GtLLinuxProcesses >> processArguments [
	"pid -> argument line of every process, from /proc/<pid>/cmdline (its arguments end with NUL)."

	| theArguments |
	theArguments := Dictionary new.
	self pidDirectories
		do: [ :aDirectory | 
			([ (aDirectory / 'cmdline') contents ] on: Error do: [ '' ])
				ifNotEmpty: [ :aString | 
					theArguments
						at: aDirectory basename asNumber
						put: (' ' join: ((aString substrings: (String with: Character null)) reject: [ :each | each isEmpty ])) ] ].
	^ theArguments
]

{ #category : 'processes' }
GtLLinuxProcesses >> processGroupListing [
	"pid -> (process group id -> start time) of every process, from /proc/<pid>/stat."

	| theProcesses |
	theProcesses := Dictionary new.
	self pidDirectories
		do: [ :aDirectory | 
			| aPid |
			aPid := aDirectory basename asNumber.
			(self statFieldsOf: aPid)
				ifNotNil: [ :theFields | theProcesses at: aPid put: (theFields at: 3) asNumber -> (theFields at: 20) ] ].
	^ theProcesses
]

{ #category : 'processes' }
GtLLinuxProcesses >> processListing [
	"pid -> (ppid -> start time) of every process, from /proc/<pid>/stat."

	| theProcesses |
	theProcesses := Dictionary new.
	self pidDirectories
		do: [ :aDirectory | 
			| aPid |
			aPid := aDirectory basename asNumber.
			(self statFieldsOf: aPid)
				ifNotNil: [ :theFields | theProcesses at: aPid put: (theFields at: 2) asNumber -> (theFields at: 20) ] ].
	^ theProcesses
]

{ #category : 'processes' }
GtLLinuxProcesses >> residentKilobytesOf: anIdentity [
	"The VmRSS line of /proc/<pid>/status, in kB whatever the page size (4, 16 or 64 KiB)."

	| aLine |
	aLine := [ (self procDirectory / anIdentity pid printString / 'status') contents lines
			detect: [ :each | each beginsWith: 'VmRSS:' ]
			ifNone: [ nil ] ] on: Error do: [ nil ].
	^ aLine ifNotNil: [ ((aLine allButFirst: 6) trimBoth substrings: ' ') first asNumber ]
]

{ #category : 'processes' }
GtLLinuxProcesses >> startTimeOf: aPid [
	^ (self statFieldsOf: aPid) ifNotNil: [ :theFields | theFields at: 20 ]
]

{ #category : 'proc' }
GtLLinuxProcesses >> statFieldsOf: aPid [
	| aFile theFields |
	aFile := self procDirectory / aPid printString / 'stat'.
	theFields := [ self fieldsOfStat: aFile contents ] on: Error do: [ ^ nil ].
	^ theFields size >= 22 ifTrue: [ theFields ] ifFalse: [ nil ]
]

{ #category : 'private' }
GtLLinuxProcesses >> utf8CharacterLocale [
	^ 'C.UTF-8'
]

{ #category : 'querying' }
GtLLinuxProcesses >> workingDirectoryOf: aPid [
	^ self linkTargetOf: self procDirectory / aPid printString / 'cwd'
]
