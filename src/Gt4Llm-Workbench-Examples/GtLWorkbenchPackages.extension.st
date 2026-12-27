Extension { #name : 'GtLWorkbenchPackages' }

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchPackages class >> loadedPackages [
	"The packages of packageNames that are loaded: a load of only some groups of the baseline leaves the others out, and a check over the workbench's packages has nothing to check in those."

	^ (self packageNames
		collect: [ :each | PackageOrganizer default packageNamed: each ifAbsent: [ nil ] ])
		reject: [ :each | each isNil ]
]
