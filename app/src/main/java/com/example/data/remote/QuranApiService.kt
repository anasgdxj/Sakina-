package com.example.data.remote

import com.squareup.moshi.JsonClass
import retrofit2.http.GET
import retrofit2.http.Path

@JsonClass(generateAdapter = true)
data class AlQuranMultiEditionResponse(
    val code: Int,
    val status: String,
    val data: List<AlQuranSurahEditionDto>
)

@JsonClass(generateAdapter = true)
data class AlQuranEditionDto(
    val identifier: String = ""
)

@JsonClass(generateAdapter = true)
data class AlQuranSurahEditionDto(
    val number: Int,
    val name: String,
    val englishName: String,
    val numberOfAyahs: Int,
    val ayahs: List<AlQuranAyahDto>,
    val edition: AlQuranEditionDto? = null
)

@JsonClass(generateAdapter = true)
data class AlQuranAyahDto(
    val number: Int, // global ayah number 1..6236
    val text: String,
    val numberInSurah: Int,
    val juz: Int,
    val page: Int,
    val hizbQuarter: Int
)

interface QuranApiService {
    @GET("surah/{surahNumber}/editions/quran-uthmani,ar.muyassar,en.sahih,tr.diyanet")
    suspend fun getSurahWithEditions(
        @Path("surahNumber") surahNumber: Int
    ): AlQuranMultiEditionResponse

    companion object {
        const val BASE_URL = "https://api.alquran.cloud/v1/"
    }
}
