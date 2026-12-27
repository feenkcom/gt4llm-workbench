"
Examples of {{gtPackage:Gt4Llm-Workbench-Requirements}}, the optional package that maps the requirements of the Agent Workbench to the examples that name them.

Most examples read a small catalog from STON text in a memory file and map the tagged methods of a fixture class, so their results do not depend on the workbench's own data file; a few check the real workbench: that every tagged example names a known requirement, that no other workbench package depends on this one, and that the workbench's menu offers the coverage. They are in {{gtClass:GtLRequirementCoverageExamples}}; {{gtClass:GtLRequirementCoverageFixture}} holds the tagged methods they map.
"
Class {
	#name : 'ManifestGt4LlmWorkbenchRequirementsExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Workbench-Requirements-Examples-Manifest',
	#package : 'Gt4Llm-Workbench-Requirements-Examples',
	#tag : 'Manifest'
}
