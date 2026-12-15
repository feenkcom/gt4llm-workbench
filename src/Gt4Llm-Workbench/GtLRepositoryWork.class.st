"
I answer, with git on fresh state, which repositories of an image hold work that exists nowhere else: uncommitted changes, commits on no remote (HEAD and every branch), stashes. A git call that fails is work that cannot be checked, never ""no work"". Refresh and Delete ask me before they remove an image.
"
Class {
	#name : 'GtLRepositoryWork',
	#superclass : 'Object',
	#instVars : [
		'processRunner'
	],
	#category : 'Gt4Llm-Workbench-Transfer',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Transfer'
}

{ #category : 'instance creation' }
GtLRepositoryWork class >> runner: aProcessRunner [
	^ self new setProcessRunner: aProcessRunner
]

{ #category : 'private' }
GtLRepositoryWork >> git: theArguments in: aRepository [
	^ processRunner
		runShort: (GtLCommand
				executable: '/usr/bin/git'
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
GtLRepositoryWork >> setProcessRunner: aProcessRunner [
	processRunner := aProcessRunner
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
