--!strict
local Profiles={}
export type Profile={label:string,seconds:number,warmup:number,pairs:number,suites:{string}}
export type Plan={id:string,seconds:number,warmup:number,pairs:number,suites:{string}}
Profiles.order={"validation","survey","precision","check"}
local values: {[string]: Profile}={
    check={label="Smoke",seconds=8,warmup=1,pairs=2,suites={"whole"}},
    validation={label="Validation",seconds=10,warmup=2,pairs=6,suites={"whole","sampler","scene"}},
    survey={label="Survey",seconds=10,warmup=2,pairs=2,suites={"light-heavy","medium-heavy","background"}},
    precision={label="Precision",seconds=25,warmup=4,pairs=8,suites={"scene","whole"}},
}
Profiles.values=values
function Profiles.resolve(id:string,seconds:number?,warmup:number?): Plan?
    local base=values[id]
    if not base or not seconds or not warmup or seconds<8 or seconds>60 or warmup<0 or warmup>12 or
        seconds%1~=0 or warmup%1~=0 then return nil end
    return {id=id,seconds=seconds,warmup=warmup,pairs=base.pairs,suites=table.clone(base.suites)}
end
return Profiles
