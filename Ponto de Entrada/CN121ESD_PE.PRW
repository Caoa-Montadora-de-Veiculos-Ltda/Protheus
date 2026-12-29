#INCLUDE "Protheus.ch"
 
/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  CN121ESD  º Autor:Eduardo Bego Mantoan  º Data ³  14/10/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ LOCALIZAÇÃO : Function CNTA121 - Medições                  º±± 
             ³ Ponto de entrada é utilizado para substituir a atualização ¹±±
             ³ do saldo padrão do sistema para que o usuário possa criar  º±±
             ³ sua própria atualização.                                   ¹±±
             ³                                                            º±±
UTILIZAÇÃO : ³ Susbstituir atualização de saldos                    	  ¹±±
±±º          ³ Gestão de Contratos                    					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
User Function CN121ESD()   //CN120ENCMD //MD130GRV

   /* Local lMedEve := PARAMIXB[1]    //lMedEve

    Local lFisico := PARAMIXB[2]    //lFisico

    Local cCronog := PARAMIXB[3]    //cCronog

    Local lFixo := PARAMIXB[4]      // lFixo

    Local lValor := PARAMIXB[5]     //lValor*/


    If Findfunction("u_F0226902") // Regras de Aplicação do Percentual de Frete -> Chamado 269 TOTVS

        If u_F0226902(CND->CND_CONTRA,CND->CND_NUMMED)  

        EndIf 

    EndIf


Return nil


