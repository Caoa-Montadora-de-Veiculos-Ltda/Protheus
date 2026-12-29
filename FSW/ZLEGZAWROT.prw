//Bibliotecas
#Include 'Protheus.ch'
#Include 'FWMVCDef.ch'
 

/*

Descricao: Fonte para apresentação da legenda da rotina em MVC CAOA - Integração Autoware
Data: 05/05/2025
Autor: Eduardo Filho

*/

User Function ZLEGZAWROT()

    Local aLegenda := {}
     
    //Monta as cores
    //AADD(aLegenda,{"BR_AZUL",       "Pedente Integração"    })
    AADD(aLegenda,{"BR_VERDE",      "Integrado com Sucesso."   })    
    AADD(aLegenda,{"BR_VERMELHO",    "Erro Integração" })
  
    BrwLegenda(" CAOA - Integração REST", "CAOA", aLegenda)

Return
