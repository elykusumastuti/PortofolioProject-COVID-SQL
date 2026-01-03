--COVID DEATHS--
Select *
From PortofolioProject..CovidDeaths
Where continent is not null
Order by 3,4

--Select *
--From PortofolioProject..CovidVaccinations
--order by 3,4

-- Select Data that we are going to be using
Select location, date, total_cases, total_deaths,(total_deaths*100.0)/nullif(total_cases, 0) AS DeathPercentage
From PortofolioProject..CovidDeaths
Where continent is not null
Order by location,date

-- Looking at Total Cases vs Total Deaths
-- Shows likelihood of dying if you contract covid in your country
Select location, date, total_cases, total_deaths,
(CAST(total_deaths AS float)/NULLIF(CAST(total_cases AS float), 0))*100 AS DeathPercentage
From PortofolioProject..CovidDeaths
Where location like '%Indonesia%' and continent is not null
Order by 1,2


-- Looking at Total Cases vs Population
-- Shows what percentage of population got Covid
Select location, date, population, total_cases, 
(CONVERT(float,total_cases)/NULLIF(CONVERT(float, population),0))*100 AS PercentPopulationInfected
From PortofolioProject..CovidDeaths
Where continent is not null
Order by 1,2

-- Looking at Countries with Highest Infection Rate compared to Population
Select location, population, 
MAX(total_cases) AS HighestInfectionCount, 
(MAX(CAST(total_cases AS float))/CAST(population AS float))*100 AS PercentPopulationInfected
From PortofolioProject..CovidDeaths
Where continent is not null
Group by location, population
Order by PercentPopulationInfected desc

-- Showing Countries with Highest Death Count per Population
Select location, 
MAX(CAST(total_deaths AS bigint)) AS TotalDeathCount
From PortofolioProject..CovidDeaths
Where continent is not null
Group by location
Order by TotalDeathCount desc 


-- Break Things down by continent
Select continent, 
MAX(CAST(total_deaths AS bigint)) AS TotalDeathCount
From PortofolioProject..CovidDeaths
Where continent is not null
Group by continent
Order by TotalDeathCount desc 

-- GLOBAL NUMBER
Select 
SUM(CONVERT(bigint, new_cases))AS TotalCases, 
SUM(CAST(new_deaths AS bigint))AS TotalDeaths, 
(SUM(CONVERT(float, new_deaths))/NULLIF(SUM(CONVERT(float, new_cases)),0))*100 AS DeathPercentage
From PortofolioProject..CovidDeaths
Where continent is not null

-- GLOBAL NUMBER BY DATE
Select date,
SUM(CONVERT(bigint, new_cases))AS TotalCases, 
SUM(CAST(new_deaths AS bigint))AS TotalDeaths, 
(SUM(CONVERT(float, new_deaths))/NULLIF(SUM(CONVERT(float, new_cases)),0))*100 AS DeathPercentage
From PortofolioProject..CovidDeaths
Where continent is not null
Group by date
Order by DeathPercentage desc



--COVID VACCINATIONS--
-- Looking at Total Population vs Vaccinations
Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
SUM(CONVERT(bigint, new_vaccinations)) OVER (Partition by dea.location order by dea.date) 
AS RollingPeopleVaccinated
From PortofolioProject..CovidDeaths dea
Join PortofolioProject..CovidVaccinations vac
	On dea.location = vac.location
	and dea.date = vac.date
Where dea.continent is not null
Order by 2,3

-- USE CTE
With PopvsVac (Continent, Location, Date, Population, New_Vaccinations, RollingPeopleVaccinated)
AS
(
Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
SUM(CONVERT(bigint, vac.new_vaccinations)) OVER (Partition by dea.location order by dea.date Rows Unbounded Preceding) 
AS RollingPeopleVaccinated
From PortofolioProject..CovidDeaths dea
Join PortofolioProject..CovidVaccinations vac
	On dea.location = vac.location
	and dea.date = vac.date
Where dea.continent is not null
)
Select *, (CONVERT(float, RollingPeopleVaccinated)/NULLIF(CONVERT(float, Population),0))*100
AS PercentPopulationVaccinated
From PopvsVac


-- TEMP TABLE
DROP Table if exists #PercentPopulationVaccinated
Create Table #PercentPopulationVaccinated
(
Continent nvarchar(255),
Location nvarchar(255),
Date datetime,
Population decimal(18,2),
New_vaccinations decimal(18,2),
RollingPeopleVaccinated decimal(18,2),
PercentVaccinated decimal(18,8),
)

Insert into #PercentPopulationVaccinated
Select 
	dea.continent, 
	dea.location, 
	dea.date, 
	CAST(dea.population AS decimal(18,2)), 
	CAST(vac.new_vaccinations AS decimal(18,2)),

SUM(CAST(NULLIF(vac.new_vaccinations,0) AS decimal(18,2)))
	OVER (Partition by dea.location order by dea.date),
CAST(SUM(CAST(NULLIF(vac.new_vaccinations,0) AS decimal(18,2)))
	OVER (Partition by dea.location order by dea.date)*100.0/dea.population AS decimal(18,8))
From PortofolioProject..CovidDeaths dea
Join PortofolioProject..CovidVaccinations vac
	On dea.location = vac.location
	and dea.date = vac.date
Where dea.continent is not null

Select *
From #PercentPopulationVaccinated
Order by Location, Date

-- Creating View to store data for later visualizations
USE PortofolioProject;
GO

SELECT name, type_desc 
FROM sys.objects 
WHERE type = 'V';

DROP VIEW IF EXISTS dbo.PercentPopulationVaccinated
GO
Create View dbo.PercentPopulationVaccinated AS
Select 
	dea.continent, 
	dea.location, 
	dea.date, 
	CAST(dea.population AS decimal(18,2)) AS Population, 
	CAST(vac.new_vaccinations AS decimal(18,2)) AS New_vaccinations,

SUM(CAST(NULLIF(vac.new_vaccinations,0) AS decimal(18,2)))
	OVER (Partition by dea.location order by dea.date) AS RollingPeopleVaccinated
From PortofolioProject..CovidDeaths dea
Join PortofolioProject..CovidVaccinations vac
	On dea.location = vac.location
	and dea.date = vac.date
Where dea.continent is not null
GO

Select *
From PercentPopulationVaccinated