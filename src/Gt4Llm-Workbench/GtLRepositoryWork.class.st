"
I tell which repositories of an image hold work that exists nowhere else: uncommitted changes, commits on no remote, stashes.

I run git when asked, on fresh state, never from the monitor's latest probe ({{gtClass:GtLWorkSession}}).

Refresh and Delete ask me ({{gtMethod:GtLRepositoryWork>>#lostWorkIn:}}) before they remove an image, so they show or refuse the loss. I look at the repositories under the installation's `pharo-local/iceberg`; a linked iceberg folder belongs to another installation and is not looked at. Unpushed means HEAD and every branch not on a remote, so a commit on a detached HEAD and a branch without upstream count. A git call that fails is work that cannot be checked, never ""no work"".
"
Class {
	#name : 'GtLRepositoryWork',
	#superclass : 'Object',
	#instVars : [
		'processes'
	],
	#category : 'Gt4Llm-Workbench-OwnWork',
	#package : 'Gt4Llm-Workbench',
	#tag : 'OwnWork'
}

{ #category : 'instance creation' }
GtLRepositoryWork class >> processes: aProcessService [
	^ self new setProcesses: aProcessService
]

{ #category : 'private' }
GtLRepositoryWork >> git: theArguments in: aRepository [
	^ processes
		runShort: (GtLCommand
				executable: processes gitExecutable
				arguments: {'-C'.
						aRepository fullName} , theArguments)
]

{ #category : 'querying' }
GtLRepositoryWork >> lostWorkIn: anImageDirectory [
	"One text per repository of the image whose work would be lost with it."

	^ (self repositoriesIn: anImageDirectory)
		inject: OrderedCollection new
		into: [ :theLost :aRepository | 
			(self workIn: aRepository)
				ifNotNil: [ :aProblem | 
					theLost
						add: (aRepository relativeTo: anImageDirectory) pathString , ' ' , aProblem ].
			theLost ]
]

{ #category : 'querying' }
GtLRepositoryWork >> repositoriesIn: anImageDirectory [
	"The git repositories under pharo-local/iceberg (owner/name); a linked iceberg folder belongs to another installation."

	| anIceberg |
	anIceberg := anImageDirectory / 'pharo-local' / 'iceberg'.
	(anIceberg exists and: [ anIceberg isSymlink not ]) ifFalse: [ ^ #() ].
	^ (anIceberg directories flatCollect: [ :anOwner | anOwner directories ])
		select: [ :each | (each / '.git') exists ]
]

{ #category : 'initialization' }
GtLRepositoryWork >> setProcesses: aProcessService [
	processes := aProcessService
]

{ #category : 'private' }
GtLRepositoryWork >> unreadableByGit: aResult [
	"A git call that fails is work that cannot be checked, never 'no work'."

	^ 'cannot be checked by git (exit ' , aResult exitCode printString , ': '
		, ((aResult errorOutput ifNil: [ '' ]) trimBoth lines
				ifEmpty: [ 'no message' ]
				ifNotEmpty: [ :theLines | theLines first ]) , ')'
]

{ #category : 'querying' }
GtLRepositoryWork >> workIn: aRepository [
	"Answers what would be lost, read with git on fresh state, or nil. Unpushed is HEAD and every branch not on a remote, so a commit on a detached HEAD and a repository without upstream count; a stash counts; a git call that fails is a refusal, not 'clean'."

	| aStatus anUnpushed aCount aStash |
	aStatus := self git: #('status' '--porcelain') in: aRepository.
	aStatus isSuccess ifFalse: [ ^ self unreadableByGit: aStatus ].
	aStatus output trimBoth ifNotEmpty: [ ^ 'has uncommitted changes' ].
	anUnpushed := self
			git: #('rev-list' '--count' 'HEAD' '--branches' '--not' '--remotes')
			in: aRepository.
	anUnpushed isSuccess ifFalse: [ ^ self unreadableByGit: anUnpushed ].
	aCount := anUnpushed output trimBoth asInteger.
	aCount
		ifNil: [ ^ 'cannot be checked by git (rev-list answered '
				, anUnpushed output trimBoth printString , ')' ].
	aCount > 0 ifTrue: [ ^ 'has ' , aCount printString , ' commits on no remote' ].
	aStash := self git: #('stash' 'list') in: aRepository.
	aStash isSuccess ifFalse: [ ^ self unreadableByGit: aStash ].
	aStash output trimBoth ifNotEmpty: [ ^ 'has stashed changes' ].
	^ nil
]
