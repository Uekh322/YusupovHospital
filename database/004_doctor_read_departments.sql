USE [HospitalBD];
GO
-- The hospital directory displays departments to doctors in read-only mode.
GRANT SELECT ON OBJECT::[dbo].[Departments] TO [DoctorRole];
GO
