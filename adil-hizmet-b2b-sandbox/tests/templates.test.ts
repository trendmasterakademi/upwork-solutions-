import {test} from 'node:test'
import assert from 'node:assert/strict'
import {screens} from '../tools/screens.ts'
import {readFileSync} from 'node:fs'
test('Ek 08 On üç ekranın veri ve şablon çıktısı',()=>{
 const views=screens(),icons=readFileSync('public/icons.svg','utf8')
 assert.equal(Object.keys(views).length,13)
 for(const [page,html] of Object.entries(views)){
  assert(!html.includes('undefined')&&!html.includes('NaN'),page)
  for(const m of html.matchAll(/icons.svg#(\w+)/g))assert(icons.includes('id="'+m[1]+'"'),page+' '+m[1])
 }
 assert(views['Müşteri'].includes('Hizmet almak istiyorum'))
 assert(views['Teklifler'].includes('6.000 TL'))
 assert(views['Ödeme'].includes('Ödemeyi simüle et'))
 assert(views['Hak ediş'].includes('5.470 TL'))
 assert(views['İtiraz'].includes('Kanıt sun'))
 assert(!views['Uzman'].includes('10.500 TL'))
})
